import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/format/dates.dart';
import '../../../core/format/decimal.dart';
import '../../../core/permissions/permissions.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/paged_page.dart';
import '../../../core/widgets/state_views.dart';
import '../data/approval_task.dart';
import '../providers/approval_providers.dart';

/// What waits for this person, from all their companies.
class InboxScreen extends ConsumerWidget {
  const InboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth is! SignedIn) return const Scaffold();
    final provider = inboxProvider(auth.me.id);
    final mayApprove =
        ref.watch(permissionsProvider).value?.approvesSomething ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Approvals'),
        actions: [
          if (mayApprove)
            IconButton(
              tooltip: 'Cover while away',
              icon: const Icon(Icons.event_busy_outlined),
              onPressed: () => context.push(Routes.cover),
            ),
        ],
      ),
      body: PagedPage(
        value: ref.watch(provider),
        onRefresh: () {
          ref.invalidate(inboxCountProvider);
          return ref.refresh(provider.future);
        },
        onLoadMore: () => ref.read(provider.notifier).loadMore(),
        itemBuilder: (task) => _TaskCard(
          task,
          // Only useful for someone who works in several companies.
          companyName: auth.me.memberships.length > 1
              ? auth.me.membershipIn(task.document.companyId)?.company.name
              : null,
        ),
        empty: const MessageView(
          icon: Icons.task_alt,
          title: 'Nothing is waiting for you',
          message:
              'Documents that need your approval or your answer show up here.',
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard(this.task, {required this.companyName});

  final ApprovalTask task;
  final String? companyName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amount = task.amount;
    return Card(
      child: InkWell(
        // Deciding happens on the page of the document, after reading it.
        onTap: () => context.push(Routes.document(task.document)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(task.number, style: theme.textTheme.titleMedium),
                  task.needsAnswer
                      ? const Tag('Answer', tone: Tone.warning)
                      : const Tag('Decide', tone: Tone.waiting),
                ],
              ),
              const SizedBox(height: 4),
              Text(task.title),
              if (amount != null)
                Text(
                  formatAmount(amount, task.currency),
                  style: theme.textTheme.titleSmall,
                ),
              const SizedBox(height: 4),
              Text(
                [
                  ?companyName,
                  task.projectName,
                  task.requester.name,
                ].join(' · '),
                style: theme.textTheme.bodySmall,
              ),
              Text(
                [
                  'Since ${formatDateTime(task.assignedAt)}',
                  if (task.dueAt case final due?) 'due ${formatDateTime(due)}',
                ].join(', '),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
