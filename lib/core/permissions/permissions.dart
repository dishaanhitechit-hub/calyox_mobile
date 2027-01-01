import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../authentication/auth_controller.dart';
import '../network/network_providers.dart';

/// The person's rights in the selected company, from `/api/permissions/mine`.
///
/// They only decide what is shown. The server checks every request itself.
class Permissions {
  const Permissions({this.company = const {}, this.projects = const {}});

  factory Permissions.fromJson(Map<String, dynamic> json) => Permissions(
    company: _keys(json['company']),
    projects: {
      for (final item
          in (json['projects'] as List).cast<Map<String, dynamic>>())
        item['project_id'] as String: _keys(item['permissions']),
    },
  );

  static Set<String> _keys(Object? list) => {...(list! as List).cast<String>()};

  /// Rights that hold in the whole company.
  final Set<String> company;

  /// Rights per project ID.
  final Map<String, Set<String>> projects;

  /// For example `allows('projects.configure', projectId: id)`.
  bool allows(String permission, {String? projectId}) =>
      company.contains(permission) ||
      (projects[projectId]?.contains(permission) ?? false);

  /// In the whole company or in at least one project.
  bool allowsAnywhere(String permission) =>
      _all.any((keys) => keys.contains(permission));

  /// Whether this person can be an approver at all.
  bool get approvesSomething =>
      _all.any((keys) => keys.any((key) => key.endsWith('.approve')));

  Iterable<Set<String>> get _all => [company, ...projects.values];
}

/// Kept per person and company, so that the rights in one company are never
/// used in another while the new ones load. Invalidate this one to refresh.
final permissionsOfProvider = FutureProvider.autoDispose
    .family<Permissions, SessionScope>(
      (ref, scope) => ref
          .watch(apiClientProvider)
          .get(
            '/api/permissions/mine',
            Permissions.fromJson,
            companyId: scope.companyId,
          ),
    );

/// The rights in the selected company.
final permissionsProvider = Provider.autoDispose<AsyncValue<Permissions>>(
  (ref) => switch (ref.watch(sessionScopeProvider)) {
    final scope? => ref.watch(permissionsOfProvider(scope)),
    null => const AsyncLoading(),
  },
);
