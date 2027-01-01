import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/dates.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/paged_page.dart';
import '../../../core/widgets/state_views.dart';
import '../data/document.dart';
import '../providers/document_providers.dart';

/// Everything that happened to the document, oldest first.
class DocumentTimeline extends ConsumerWidget {
  const DocumentTimeline(this.document, {super.key});

  final DocumentRef document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = timelineProvider(document);
    return PagedPage(
      value: ref.watch(provider),
      onRefresh: () => ref.refresh(provider.future),
      onLoadMore: () => ref.read(provider.notifier).loadMore(),
      itemBuilder: _Entry.new,
      empty: const MessageView(icon: Icons.history, title: 'No history yet'),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry(this.entry);

  final TimelineEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.only(left: 12, bottom: 8),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: theme.colorScheme.primary, width: 3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [entry.label, ?entry.detail].join(' · '),
            style: theme.textTheme.titleSmall,
          ),
          Text(
            '${entry.actor} · ${formatDateTime(entry.at)} · '
            'revision ${entry.revision}',
            style: theme.textTheme.bodySmall,
          ),
          if (entry.remarks case final remarks?) Text('“$remarks”'),
        ],
      ),
    );
  }
}

/// Every saved version of the content, newest first.
class DocumentRevisions extends ConsumerWidget {
  const DocumentRevisions(this.document, {super.key});

  final DocumentRef document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = revisionsProvider(document);
    return PagedPage(
      value: ref.watch(provider),
      onRefresh: () => ref.refresh(provider.future),
      onLoadMore: () => ref.read(provider.notifier).loadMore(),
      itemBuilder: (revision) => Card(
        child: ListTile(
          title: Text('Revision ${revision.number}'),
          subtitle: Text(
            [
              revision.savedBy,
              formatDateTime(revision.savedAt),
              switch (revision) {
                Revision(number: 1) => 'first version',
                Revision(changeCount: 1) => '1 change',
                _ => '${revision.changeCount} changes',
              },
            ].join(' · '),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(Routes.revision(document, revision.number)),
        ),
      ),
      empty: const MessageView(icon: Icons.history, title: 'No revisions yet'),
    );
  }
}
