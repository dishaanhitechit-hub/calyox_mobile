import 'package:clayox_mobile/core/authentication/auth_state.dart';
import 'package:clayox_mobile/core/authentication/me.dart';
import 'package:clayox_mobile/core/network/api_exception.dart';
import 'package:clayox_mobile/core/routing/guard.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_server.dart';

void main() {
  String? go(AuthState auth, String location) =>
      guard(auth, Uri.parse(location));

  final person = Me.fromJson(me());
  final signedIn = SignedIn(person, company: person.memberships.first.company);
  final noCompany = SignedIn(person);
  const protected = [
    '/home',
    '/projects',
    '/projects/p1',
    '/profile',
    '/profile/password',
    '/profile/devices',
    '/company',
  ];

  test('signed-out people only reach the sign-in pages', () {
    for (final path in protected) {
      expect(go(const SignedOut(), path), '/login', reason: path);
    }
    expect(go(const SignedOut(), '/login'), isNull);
    expect(go(const SignedOut(), '/forgot-password'), isNull);
  });

  test('nothing opens before the sign-in is known', () {
    for (final auth in const [
      AuthLoading(),
      AuthUnavailable(ApiException.sessionEnded),
    ]) {
      for (final path in protected) {
        expect(go(auth, path), startsWith('/splash'), reason: path);
      }
      expect(go(auth, '/splash'), isNull);
    }
  });

  test('a company must be chosen first', () {
    expect(go(noCompany, '/home'), '/company');
    expect(go(noCompany, '/projects/p1'), '/company');
    expect(go(noCompany, '/company'), isNull);
  });

  test('signed-in people go everywhere except back to sign-in', () {
    for (final path in protected) {
      expect(go(signedIn, path), isNull, reason: path);
    }
    expect(go(signedIn, '/login'), '/home');
    expect(go(signedIn, '/splash'), '/home');
  });

  test('a link that opened the app survives the sign-in', () {
    final splash = go(const AuthLoading(), '/projects/p1')!;
    final login = go(const SignedOut(), splash)!;
    expect(login, startsWith('/login?from='));
    expect(go(signedIn, login), '/projects/p1');
  });

  test('never follows a link out of the app or in a circle', () {
    for (final from in ['https://evil.example', '//evil.example', '/login']) {
      final location = Uri(path: '/login', queryParameters: {'from': from});
      expect(guard(signedIn, location), '/home', reason: from);
    }
  });
}
