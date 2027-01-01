import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../files/file_tools.dart';
import '../network/api_exception.dart';
import '../network/network_providers.dart';
import '../network/request_context.dart';
import '../storage/session_store.dart';
import 'auth_repository.dart';
import 'auth_state.dart';
import 'me.dart';
import 'session_tokens.dart';

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// Who is signed in and which company they work in. Providers with company
/// data watch this, so nothing from another person or company stays on screen.
typedef SessionScope = ({String userId, String companyId});

final sessionScopeProvider = Provider<SessionScope?>(
  (ref) => switch (ref.watch(authControllerProvider)) {
    SignedIn(:final me, :final company?) => (
      userId: me.id,
      companyId: company.id,
    ),
    _ => null,
  },
);

extension RequireScope on Ref {
  /// Rebuilds the provider when the person or company changes.
  SessionScope requireScope() =>
      watch(sessionScopeProvider) ?? (throw ApiException.sessionEnded);
}

class AuthController extends Notifier<AuthState> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);
  SessionTokens get _tokens => ref.read(sessionTokensProvider);
  SessionStore get _store => ref.read(sessionStoreProvider);
  RequestContext get _context => ref.read(requestContextProvider);

  @override
  AuthState build() {
    _context
      ..onSessionEnded = _onSessionEnded
      ..onCompanyDenied = _onCompanyDenied;
    unawaited(Future.microtask(restore));
    return const AuthLoading();
  }

  /// Continues the saved sign-in, if there is one.
  Future<void> restore() async {
    state = const AuthLoading();
    final epoch = _tokens.epoch;
    final saved = await _store.readRefreshToken();
    if (epoch != _tokens.epoch) return;
    if (saved == null) {
      state = const SignedOut();
      return;
    }
    await _load();
  }

  /// Throws [ApiException] when the email or password is refused.
  Future<void> login(String email, String password) async {
    final tokens = await _repository.login(email, password);
    await _tokens.start(tokens);
    state = const AuthLoading();
    await _load();
  }

  Future<void> selectCompany(CompanyRef company) async {
    final current = state;
    if (current is! SignedIn) return;
    _enter(current.me, company);
    await _remember(current.me, company);
  }

  /// Asks the server again for the person's details, companies and projects.
  Future<void> reload() async {
    final epoch = _tokens.epoch;
    final me = await _repository.me();
    final current = state;
    if (epoch != _tokens.epoch || current is! SignedIn) return;
    _enter(me, _choose(me, current.company));
  }

  /// Always signs out on this phone. Tells the server too when it can.
  Future<void> logout() async {
    final token = await _store.readRefreshToken();
    String? message;
    if (token != null) {
      try {
        await _repository.logout(token).timeout(const Duration(seconds: 8));
      } on Object {
        message =
            'You are signed out on this phone, but the server could not be '
            'reached. This phone may still show in your signed-in devices.';
      }
    }
    await _signOut(message);
  }

  /// Throws [ApiException] and stays signed in when the server refuses.
  Future<void> logoutEverywhere() async {
    await _repository.logoutAll();
    await _signOut(null);
  }

  Future<void> _signOut(String? message) async {
    await _tokens.clear();
    _leave(message);
  }

  Future<void> _load() async {
    final epoch = _tokens.epoch;
    try {
      final me = await _repository.me();
      final saved = await _store.readCompany();
      if (epoch != _tokens.epoch) return;
      final company = saved != null && saved['user_id'] == me.id
          ? CompanyRef.fromJson(saved)
          : null;
      _enter(me, _choose(me, company));
    } on ApiException catch (error) {
      // After a refused refresh the person is already signed out.
      if (epoch == _tokens.epoch) state = AuthUnavailable(error);
    }
  }

  /// Keeps the wanted company if it is still allowed. With one company there
  /// is nothing to choose.
  CompanyRef? _choose(Me me, CompanyRef? wanted) {
    if (me.membershipIn(wanted?.id) case final membership?) {
      return membership.company;
    }
    if (me.isSuperAdmin) return wanted;
    return me.memberships.length == 1 ? me.memberships.single.company : null;
  }

  Future<void> _remember(Me me, CompanyRef company) =>
      _store.writeCompany({...company.toJson(), 'user_id': me.id});

  void _enter(Me me, CompanyRef? company) {
    _context.companyId = company?.id;
    state = SignedIn(me, company: company);
  }

  void _leave(String? message) {
    unawaited(ref.read(fileToolsProvider).clear());
    _context.companyId = null;
    state = SignedOut(message: message);
  }

  void _onSessionEnded(ApiException reason) => _leave(reason.message);

  Future<void> _onCompanyDenied(String companyId) async {
    final current = state;
    if (current is! SignedIn || current.company?.id != companyId) return;
    if (current.me.isSuperAdmin) {
      _enter(current.me, null);
      return;
    }
    try {
      await reload();
    } on ApiException {
      // The screen already shows why its own request failed.
    }
  }
}
