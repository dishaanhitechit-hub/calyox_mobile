import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/permissions/permissions.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/paged_page.dart';
import '../../../core/widgets/search_box.dart';
import '../../../core/widgets/state_views.dart';
import '../data/project.dart';
import '../providers/project_providers.dart';

class ProjectsScreen extends ConsumerStatefulWidget {
  const ProjectsScreen({super.key});

  @override
  ConsumerState<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends ConsumerState<ProjectsScreen> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final scope = ref.watch(sessionScopeProvider);
    if (scope == null) return const Scaffold();
    final provider = projectListProvider((scope: scope, search: _search));
    final seesAll =
        ref.watch(permissionsProvider).value?.allows('projects.view') ?? false;
    return Scaffold(
      appBar: AppBar(title: Text(seesAll ? 'All projects' : 'My projects')),
      body: Column(
        children: [
          SearchBox(
            hint: 'Search by name or code',
            onSearch: (text) => setState(() => _search = text),
          ),
          Expanded(
            child: PagedPage(
              value: ref.watch(provider),
              onRefresh: () => ref.refresh(provider.future),
              onLoadMore: () => ref.read(provider.notifier).loadMore(),
              itemBuilder: _ProjectCard.new,
              empty: _search.isEmpty
                  ? MessageView(
                      icon: Icons.apartment_outlined,
                      title: 'No projects yet',
                      message: seesAll
                          ? 'This company has no projects.'
                          : 'You have not been added to a project. Your '
                                'administrator can add you.',
                    )
                  : const MessageView(
                      icon: Icons.search_off,
                      title: 'No project matches your search',
                      message: 'Check the spelling, or search by code.',
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  const _ProjectCard(this.project);

  final Project project;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      title: Text(project.name),
      subtitle: Text(
        [
          project.code,
          if (project.location case final place? when place.isNotEmpty) place,
        ].join(' · '),
      ),
      trailing: project.isActive
          ? const Icon(Icons.chevron_right)
          : const Tag('Inactive'),
      onTap: () => context.push(Routes.project(project.id)),
    ),
  );
}
