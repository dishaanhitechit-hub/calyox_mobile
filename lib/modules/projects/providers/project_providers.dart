import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/network/paged.dart';
import '../../../core/network/paged_notifier.dart';
import '../data/project.dart';
import '../data/project_repository.dart';

/// Projects of the selected company. The argument is the search text.
final projectListProvider = AsyncNotifierProvider.autoDispose
    .family<ProjectListNotifier, PagedList<Project>, String>(
      ProjectListNotifier.new,
    );

class ProjectListNotifier extends PagedNotifier<Project> {
  ProjectListNotifier(this.search);

  final String search;

  @override
  Future<PagedList<Project>> build() {
    ref.requireScope();
    return loadFirst();
  }

  @override
  Future<Paged<Project>> fetch(int page) =>
      ref.read(projectRepositoryProvider).list(page: page, search: search);

  @override
  String idOf(Project item) => item.id;
}

final projectProvider = FutureProvider.autoDispose.family<Project, String>((
  ref,
  id,
) {
  ref.requireScope();
  return ref.watch(projectRepositoryProvider).get(id);
});

final projectMembersProvider = FutureProvider.autoDispose
    .family<List<ProjectMember>, String>((ref, id) {
      ref.requireScope();
      return ref.watch(projectRepositoryProvider).members(id);
    });
