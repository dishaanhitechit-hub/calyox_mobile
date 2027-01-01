import '../../modules/documents/data/document.dart';
import '../authentication/auth_state.dart';

abstract final class Routes {
  static const splash = '/splash';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const company = '/company';
  static const home = '/home';
  static const projects = '/projects';
  static const profile = '/profile';
  static const changePassword = '/profile/password';
  static const devices = '/profile/devices';

  static const approvals = '/approvals';
  static const cover = '/approvals/cover';
  static const newCover = '/approvals/cover/new';
  static const documents = '/documents';
  static const newRequisition = '/documents/new-requisition';

  static String project(String id) => '/projects/$id';

  /// The company is in the address, because an approval can belong to another
  /// company than the selected one.
  static String document(DocumentRef document) =>
      '/documents/${document.companyId}/${document.type}/${document.id}';
  static String editDocument(DocumentRef document) =>
      '${Routes.document(document)}/edit';
  static String revision(DocumentRef document, int number) =>
      '${Routes.document(document)}/revisions/$number';
}

const _entry = {Routes.splash, Routes.login, Routes.forgotPassword};

/// Where to send the person instead of [location], or null to let them in.
String? guard(AuthState auth, Uri location) {
  final path = location.path;
  final from = _wanted(location);
  return switch (auth) {
    AuthLoading() || AuthUnavailable() =>
      path == Routes.splash ? null : _with(Routes.splash, from),
    SignedOut() =>
      path == Routes.login || path == Routes.forgotPassword
          ? null
          // Only a link that started the app is remembered. After signing
          // out, the next person must not land on the last person's page.
          : _with(Routes.login, path == Routes.splash ? from : null),
    SignedIn(company: null) => path == Routes.company ? null : Routes.company,
    SignedIn() => _entry.contains(path) ? from ?? Routes.home : null,
  };
}

/// The page asked for: the location itself, or the one it carries in `from`.
String? _wanted(Uri location) {
  if (!_entry.contains(location.path)) {
    // During loading the current page is kept, so it can be reopened.
    return location.path == '/' || location.path == Routes.company
        ? null
        : location.toString();
  }
  final from = Uri.tryParse(location.queryParameters['from'] ?? '');
  final isOwnPage =
      from != null &&
      !from.hasScheme &&
      !from.hasAuthority &&
      from.path.startsWith('/') &&
      !_entry.contains(from.path);
  return isOwnPage ? from.toString() : null;
}

String _with(String path, String? from) => from == null || from == Routes.home
    ? path
    : Uri(path: path, queryParameters: {'from': from}).toString();
