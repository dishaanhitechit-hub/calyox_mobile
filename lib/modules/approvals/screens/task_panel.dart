import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/dates.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/state_views.dart';
import '../../documents/data/document.dart';
import '../../documents/screens/action_screen.dart';
import '../data/approval_repository.dart';
import '../data/approval_task.dart';
import '../data/approval_wording.dart';
import '../providers/approval_providers.dart';

/// What this person can decide or answer about the document on the page.
class TaskPanel extends ConsumerWidget {
  const TaskPanel({required this.document, required this.revision, super.key});

  final DocumentRef document;

  /// The version of the content that is on the page now.
  final int revision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasks = ref.watch(documentTasksProvider(document));
    if (tasks.hasError && !tasks.hasValue) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NoticeBox(
              'Your approvals could not be loaded. '
              '${ApiException.from(tasks.error!).message}',
              isError: true,
            ),
            TextButton(
              onPressed: () => ref.invalidate(documentTasksProvider(document)),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final task in tasks.value ?? const <ApprovalTask>[])
          if (task.actions.any(taskLooks.containsKey))
            _TaskCard(task, revision: revision),
      ],
    );
  }
}

class _TaskCard extends ConsumerWidget {
  const _TaskCard(this.task, {required this.revision});

  final ApprovalTask task;
  final int revision;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final level = [
      'Level ${task.levelNo} of ${task.levelCount}',
      ?task.levelName,
    ].join(', ');
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: theme.colorScheme.onSecondaryContainer),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  task.needsAnswer
                      ? '${task.assignee.name} asks you a question'
                      : task.status == 'WAITING_REPLY'
                      ? 'Waiting for the answer to your question'
                      : 'This needs your approval',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                [
                  level,
                  if (task.onBehalfOf case final person?)
                    'on behalf of ${person.name}',
                  if (task.dueAt case final due?) 'due ${formatDateTime(due)}',
                ].join(' · '),
              ),
              if (task.question case final question?) ...[
                const SizedBox(height: 8),
                Text('Question: $question'),
              ],
              if (task.answer case final answer?) ...[
                const SizedBox(height: 4),
                Text('Answer: $answer'),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final action in task.actions)
                    if (taskLooks[action] case final look?)
                      look.primary
                          ? FilledButton(
                              onPressed: () => _ask(context, ref, action, look),
                              child: Text(look.label),
                            )
                          : OutlinedButton(
                              onPressed: () => _ask(context, ref, action, look),
                              child: Text(look.label),
                            ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _ask(
    BuildContext context,
    WidgetRef ref,
    String action,
    TaskLook look,
  ) {
    final repository = ref.read(approvalRepositoryProvider);
    // Taken now. If a newer version loads behind the page that asks, the
    // server still hears about the one that was read.
    final read = revision;
    return askAndSend(
      context,
      DocumentAction(
        title: look.title,
        hint: look.hint,
        submit: look.submit,
        done: look.done,
        text: look.text,
        textRequired: action != 'approve' || task.remarksRequired,
        danger: look.danger,
        people: look.asksPerson
            ? (search) => repository.candidates(task, search)
            : null,
        send: (text, personId) => repository.act(
          task,
          action,
          revision: read,
          remarks: text,
          userId: personId,
        ),
      ),
    );
  }
}
