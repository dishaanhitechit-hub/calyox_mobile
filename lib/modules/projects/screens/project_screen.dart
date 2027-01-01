import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/permissions/permissions.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/common.dart';
import '../../../core/format/dates.dart';
import '../../../core/widgets/state_views.dart';
import '../data/project.dart';
import '../providers/project_providers.dart';

class ProjectScreen extends ConsumerWidget {
  const ProjectScreen({required this.projectId, super.key});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The server shows the members only to people who may change them.
    final seesMembers =
        ref
            .watch(permissionsProvider)
            .value
            ?.allows('projects.configure', projectId: projectId) ??
        false;
    return Scaffold(
      appBar: AppBar(title: const Text('Project')),
      body: AsyncPage(
        value: ref.watch(projectProvider(projectId)),
        onRefresh: () {
          ref
            ..invalidate(permissionsOfProvider)
            ..invalidate(projectMembersProvider(projectId));
          return ref.refresh(projectProvider(projectId).future);
        },
        slivers: (project) => [
          SliverToBoxAdapter(child: _Details(project)),
          if (seesMembers) SliverToBoxAdapter(child: _Members(projectId)),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details(this.project);

  final Project project;

  @override
  Widget build(BuildContext context) {
    final start = project.startDate;
    final end = project.endDate;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            project.name,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        if (!project.isActive)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Tag('Inactive'),
            ),
          ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DetailRow('Code', project.code),
                DetailRow('Location', project.location),
                DetailRow(
                  'Start date',
                  start == null ? null : formatDate(start),
                ),
                DetailRow('End date', end == null ? null : formatDate(end)),
                DetailRow('Description', project.description),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Members extends ConsumerWidget {
  const _Members(this.projectId);

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = projectMembersProvider(projectId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Members'),
        ref
            .watch(provider)
            .when(
              data: (members) => members.isEmpty
                  ? const Text('Nobody has been added yet.')
                  : Card(
                      child: Column(
                        children: [
                          for (final member in members)
                            ListTile(
                              title: Text(member.fullName),
                              subtitle: Text(member.jobTitle ?? member.email),
                            ),
                        ],
                      ),
                    ),
              error: (error, _) => MessageView.error(
                ApiException.from(error),
                onRetry: () => ref.invalidate(provider),
              ),
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Loading members',
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
