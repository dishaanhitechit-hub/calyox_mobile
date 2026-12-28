import '../network/api_exception.dart';
import 'me.dart';

sealed class AuthState {
  const AuthState();
}

/// The app is finding out who is signed in.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// There is a saved sign-in, but the server could not be asked about it.
class AuthUnavailable extends AuthState {
  const AuthUnavailable(this.error);
  final ApiException error;
}

class SignedOut extends AuthState {
  const SignedOut({this.message});

  /// Why the person was signed out, if they did not ask for it.
  final String? message;
}

class SignedIn extends AuthState {
  const SignedIn(this.me, {this.company});

  final Me me;

  /// Null until the person chooses one.
  final CompanyRef? company;

  Membership? get membership => me.membershipIn(company?.id);
}
