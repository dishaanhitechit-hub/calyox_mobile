import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/network/paged.dart';
import '../../../core/network/paged_notifier.dart';
import '../data/project.dart';
import '../data/project_repository.dart';

/// The company is part of the question, so that the projects of one company
/// never show in another while the new ones load.
typedef ProjectQuery = ({SessionScope scope, String search});

final projectListProvider = AsyncNotifierProvider.autoDispose
    .family<ProjectListNotifier, PagedList<Project>, ProjectQuery>(
      ProjectListNotifier.new,
    );

class ProjectListNotifier extends PagedNotifier<Project> {
  ProjectListNotifier(this.query);

  final ProjectQuery query;

  @override
  Future<PagedList<Project>> build() => loadFirst();

  @override
  Future<Paged<Project>> fetch(int page) => ref
      .read(projectRepositoryProvider)
      .list(page: page, search: query.search, companyId: query.scope.companyId);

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
