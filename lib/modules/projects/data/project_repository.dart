import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged.dart';
import '../../../core/widgets/choice_fields.dart';
import 'project.dart';

class ProjectRepository {
  const ProjectRepository(this._api);

  final ApiClient _api;

  Future<Paged<Project>> list({
    int page = 1,
    String search = '',
    String? companyId,
  }) => _api.getPage(
    '/api/projects',
    Project.fromJson,
    page: page,
    query: {'q': search},
    companyId: companyId,
  );

  Future<Paged<Choice>> choices(String companyId, String search) =>
      _api.getPage(
        '/api/projects',
        (json) => Choice(
          json['id'] as String,
          json['name'] as String,
          hint: json['code'] as String,
        ),
        query: {'q': search},
        companyId: companyId,
      );

  Future<Project> get(String id) =>
      _api.get('/api/projects/${Uri.encodeComponent(id)}', Project.fromJson);

  Future<List<ProjectMember>> members(String id) => _api.getList(
    '/api/projects/${Uri.encodeComponent(id)}/members',
    ProjectMember.fromJson,
  );
}

final projectRepositoryProvider = Provider(
  (ref) => ProjectRepository(ref.watch(apiClientProvider)),
);
