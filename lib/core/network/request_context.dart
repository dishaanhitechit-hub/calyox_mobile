import 'api_exception.dart';

/// What every request needs to know, kept apart from the sign-in logic so
/// that the network layer does not depend on it.
class RequestContext {
  String? companyId;

  /// The server no longer accepts this sign-in.
  void Function(ApiException reason)? onSessionEnded;

  /// The person lost access to this company while the app was open.
  void Function(String companyId)? onCompanyDenied;
}
