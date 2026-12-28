import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged.dart';
import 'project.dart';

class ProjectRepository {
  const ProjectRepository(this._api);

  final ApiClient _api;

  Future<Paged<Project>> list({required int page, String search = ''}) => _api
      .getPage('/api/projects', Project.fromJson, page: page, search: search);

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
