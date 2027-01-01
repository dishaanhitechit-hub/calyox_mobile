import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/permissions.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/common.dart';
import '../../approvals/providers/approval_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const _shown = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth is! SignedIn) return const Scaffold();
    final projects = auth.membership?.projects ?? const [];
    final rights = ref.watch(permissionsProvider).value ?? const Permissions();
    final seesAll = rights.allows('projects.view');

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          spacing: 10,
          children: [
            LogoMark(),
            Flexible(child: Text('Clayox')),
          ],
        ),
      ),
      body: AsyncPage(
        value: AsyncData(auth),
        onRefresh: () async {
          ref
            ..invalidate(permissionsOfProvider)
            ..invalidate(inboxCountProvider);
          try {
            await ref.read(authControllerProvider.notifier).reload();
          } on ApiException catch (error) {
            // The page keeps its content, so say why nothing changed.
            if (context.mounted) showMessage(context, error.message);
          }
        },
        slivers: (_) => [
          SliverList.list(
            children: [
              const SizedBox(height: 8),
              _Panel(
                title: '${_greeting(DateTime.now())}, ${auth.me.firstName}',
                children: [
                  _CompanyCard(auth),
                  _InboxCard(auth.me.id),
                  if (rights.allowsAnywhere('requisitions.create'))
                    FilledButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add requisition'),
                      onPressed: () => context.push(Routes.newRequisition),
                    ),
                ],
              ),
              const SectionTitle('Your projects'),
              if (projects.isEmpty)
                Text(
                  seesAll
                      ? 'You are not a member of a project, but you can see '
                            'all projects of this company.'
                      : 'You have not been added to a project yet. Your '
                            'administrator can add you.',
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (final project in projects.take(_shown))
                        ListTile(
                          title: Text(project.name),
                          subtitle: Text(project.code),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push(Routes.project(project.id)),
                        ),
                    ],
                  ),
                ),
              if (seesAll || projects.length > _shown) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => context.go(Routes.projects),
                  child: Text(
                    seesAll
                        ? 'See all projects'
                        : 'See all ${projects.length} projects',
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  static String _greeting(DateTime now) => switch (now.hour) {
    < 12 => 'Good morning',
    < 17 => 'Good afternoon',
    _ => 'Good evening',
  };
}

/// The grey box at the top: where you work, and what to do next.
class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
            child: Semantics(
              header: true,
              child: Text(title, style: theme.textTheme.headlineSmall),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _CompanyCard extends StatelessWidget {
  const _CompanyCard(this.auth);

  final SignedIn auth;

  @override
  Widget build(BuildContext context) {
    final canSwitch = auth.me.canSwitchCompany;
    final role = auth.me.isSuperAdmin
        ? 'Super Admin'
        : (auth.membership?.isCompanyAdmin ?? false)
        ? 'Company Admin'
        : null;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.domain),
        title: Text(auth.company?.name ?? ''),
        subtitle: Text([auth.company?.code, ?role].join(' · ')),
        trailing: canSwitch ? const Text('Switch') : null,
        onTap: canSwitch ? () => context.push(Routes.company) : null,
      ),
    );
  }
}

class _InboxCard extends ConsumerWidget {
  const _InboxCard(this.userId);

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(inboxCountProvider(userId)).value;
    return Card(
      child: ListTile(
        leading: Badge.count(
          count: waiting ?? 0,
          isLabelVisible: (waiting ?? 0) > 0,
          child: const Icon(Icons.task_alt),
        ),
        title: const Text('Approvals'),
        subtitle: switch (waiting) {
          null => null,
          0 => const Text('Nothing is waiting for you'),
          1 => const Text('1 document is waiting for you'),
          _ => Text('$waiting documents are waiting for you'),
        },
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go(Routes.approvals),
      ),
    );
  }
}
