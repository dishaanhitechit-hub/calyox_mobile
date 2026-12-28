import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/permissions.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/common.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const _shown = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth is! SignedIn) return const Scaffold();
    final projects = auth.membership?.projects ?? const [];
    final seesAll =
        ref.watch(permissionsProvider).value?.allows('projects.view') ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Clayox')),
      body: AsyncPage(
        value: AsyncData(auth),
        onRefresh: () async {
          ref.invalidate(permissionsProvider);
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
              Semantics(
                header: true,
                child: Text(
                  '${_greeting(DateTime.now())}, ${auth.me.firstName}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 16),
              _CompanyCard(auth),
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
