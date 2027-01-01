import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/format/dates.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/paged_page.dart';
import '../../../core/widgets/state_views.dart';
import '../../documents/providers/document_providers.dart';
import '../data/approval_repository.dart';
import '../data/delegation.dart';
import '../providers/approval_providers.dart';

/// Who takes over new approvals while someone is away.
class CoverScreen extends ConsumerWidget {
  const CoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    if (auth is! SignedIn || auth.company == null) return const Scaffold();
    final companyId = auth.company!.id;
    final provider = delegationsProvider(companyId);
    final types = ref.watch(documentTypesProvider(companyId)).value ?? const {};
    final projects = {
      for (final project in auth.membership?.projects ?? const [])
        project.id: project.name,
    };
    final today = toDay(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Cover while away')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Arrange cover'),
        onPressed: () => context.push(Routes.newCover),
      ),
      body: PagedPage(
        hasFloatingButton: true,
        value: ref.watch(provider),
        onRefresh: () => ref.refresh(provider.future),
        onLoadMore: () => ref.read(provider.notifier).loadMore(),
        itemBuilder: (cover) => _CoverCard(
          cover,
          tag: cover.tag(today),
          covers: [
            cover.type == null
                ? 'All documents'
                : types[cover.type] ?? cover.type!,
            if (cover.projectId != null)
              projects[cover.projectId] ?? 'One project',
          ].join(' · '),
          // People can only set up and end their own.
          onEnd: cover.isOpen(today) && cover.approver.id == auth.me.id
              ? () => _end(context, ref, companyId, cover)
              : null,
        ),
        empty: MessageView(
          icon: Icons.event_busy_outlined,
          title: 'No cover arranged',
          message:
              'While you are away, new approvals for you in '
              '${auth.company!.name} can go to a colleague. What you already '
              'have stays with you. Pass it on from its own page.',
        ),
      ),
    );
  }

  static Future<void> _end(
    BuildContext context,
    WidgetRef ref,
    String companyId,
    Delegation cover,
  ) async {
    final sure = await confirm(
      context,
      title: 'End this cover?',
      message:
          'New approvals come to you again. What ${cover.colleague.name} '
          'already has stays with them.',
      action: 'End',
    );
    if (!sure) return;
    String message;
    try {
      await ref
          .read(approvalRepositoryProvider)
          .endDelegation(companyId, cover.id);
      message = 'The cover has ended.';
    } on ApiException catch (error) {
      message = error.message;
    }
    if (!context.mounted) return;
    ref.invalidate(delegationsProvider);
    showMessage(context, message);
  }
}

class _CoverCard extends StatelessWidget {
  const _CoverCard(
    this.cover, {
    required this.tag,
    required this.covers,
    required this.onEnd,
  });

  final Delegation cover;
  final Tag tag;
  final String covers;
  final VoidCallback? onEnd;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${cover.colleague.name} for ${cover.approver.name}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              tag,
            ],
          ),
          const SizedBox(height: 4),
          Text('${formatDay(cover.firstDay)} – ${formatDay(cover.lastDay)}'),
          Text(covers),
          if (cover.reason case final reason?) Text(reason),
          if (onEnd != null)
            TextButton(onPressed: onEnd, child: const Text('End')),
        ],
      ),
    ),
  );
}
