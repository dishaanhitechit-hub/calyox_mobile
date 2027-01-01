import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/dates.dart';
import '../../../core/format/words.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/state_views.dart';
import '../../documents/data/document.dart';
import '../data/approval_cycle.dart';
import '../data/approval_wording.dart';
import '../providers/approval_providers.dart';

/// Every time the document was sent for approval, newest first.
class ApprovalHistory extends ConsumerWidget {
  const ApprovalHistory(this.document, {super.key});

  final DocumentRef document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = cyclesProvider(document);
    return AsyncPage(
      value: ref.watch(provider),
      onRefresh: () => ref.refresh(provider.future),
      slivers: (cycles) {
        final newest = [...cycles]
          ..sort((a, b) => b.number.compareTo(a.number));
        return [
          if (newest.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: MessageView(
                icon: Icons.approval_outlined,
                title: 'Not sent for approval yet',
              ),
            )
          else
            SliverList.separated(
              itemCount: newest.length,
              itemBuilder: (_, index) => _CycleCard(newest[index]),
              separatorBuilder: (_, _) => const SizedBox(height: 12),
            ),
        ];
      },
    );
  }
}

class _CycleCard extends StatelessWidget {
  const _CycleCard(this.cycle);

  final ApprovalCycle cycle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _titled('Round ${cycle.number}', cycleTag(cycle.status), theme),
            const SizedBox(height: 4),
            Text(
              [
                'Revision ${cycle.revision}, sent by ${cycle.requester.name}, '
                    '${formatDateTime(cycle.startedAt)}',
                ?cycle.workflow,
              ].join(' · '),
              style: theme.textTheme.bodySmall,
            ),
            if (cycle.problems.isNotEmpty) ...[
              const SizedBox(height: 12),
              NoticeBox(
                [
                  'Nobody can approve this yet. An admin has to correct the '
                      'setup.',
                  ...cycle.problems,
                ].join('\n'),
                isError: true,
              ),
            ],
            for (final level in cycle.levels) ...[
              const SizedBox(height: 16),
              _titled(levelTitle(level), levelTag(level.status), theme),
              if (level.people.length > 1) Text(completionWords(level)),
              for (final person in level.people) _Approver(person),
            ],
            if (cycle.steps.isNotEmpty)
              ExpansionTile(
                title: const Text('Every step'),
                tilePadding: EdgeInsets.zero,
                shape: const Border(),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final step in cycle.steps)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(_stepWords(step)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static Widget _titled(String title, Widget tag, ThemeData theme) => Wrap(
    spacing: 8,
    runSpacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(title, style: theme.textTheme.titleSmall),
      tag,
    ],
  );

  static String _stepWords(ApprovalStep step) {
    final by = step.actor == null
        ? null
        : step.onBehalfOf == null
        ? step.actor
        : '${step.actor} for ${step.onBehalfOf}';
    return [
      formatDateTime(step.at),
      step.level == null
          ? words(step.action)
          : '${words(step.action)}, level ${step.level}',
      ?by,
      if (step.remarks case final remarks?) '“$remarks”',
    ].join(' · ');
  }
}

class _Approver extends StatelessWidget {
  const _Approver(this.person);

  final ApproverLine person;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8, left: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          [
            person.onBehalfOf == null
                ? person.name
                : '${person.name} for ${person.onBehalfOf}',
            taskStatusWords(person.status),
            if (person.actedAt case final at?) formatDateTime(at),
          ].join(' · '),
        ),
        if (person.question case final question?) Text('Question: $question'),
        if (person.answer case final answer?) Text('Answer: $answer'),
        if (person.remarks case final remarks?) Text('“$remarks”'),
      ],
    ),
  );
}
