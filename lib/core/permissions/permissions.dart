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
}

final permissionsProvider = FutureProvider<Permissions>((ref) {
  ref.requireScope();
  return ref
      .watch(apiClientProvider)
      .get('/api/permissions/mine', Permissions.fromJson);
});
