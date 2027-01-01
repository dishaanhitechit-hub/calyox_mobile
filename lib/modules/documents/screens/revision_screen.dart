import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/dates.dart';
import '../../../core/format/words.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/common.dart';
import '../data/document.dart';
import '../data/document_wording.dart';
import '../providers/document_providers.dart';

/// What a document said at one time, and what was different from before.
class RevisionScreen extends ConsumerWidget {
  const RevisionScreen(this.document, this.number, {super.key});

  final DocumentRef document;
  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = revisionProvider((document: document, number: number));
    return Scaffold(
      appBar: AppBar(title: Text('Revision $number')),
      body: AsyncPage(
        value: ref.watch(provider),
        onRefresh: () => ref.refresh(provider.future),
        slivers: (revision) => [
          SliverList.list(
            children: [
              Text(
                'Saved by ${revision.savedBy}, '
                '${formatDateTime(revision.savedAt)}',
              ),
              if (revision.changes.isNotEmpty) ...[
                const SectionTitle('What changed'),
                for (final change in revision.changes)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pathWords(change.path),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          const Text('Before'),
                          _indented(_Content(change.before)),
                          const SizedBox(height: 4),
                          const Text('After'),
                          _indented(_Content(change.after)),
                        ],
                      ),
                    ),
                  ),
              ],
              const SectionTitle('Full content'),
              _Content(revision.content),
            ],
          ),
        ],
      ),
    );
  }
}

Widget _indented(Widget child) =>
    Padding(padding: const EdgeInsets.only(left: 12), child: child);

/// Shows saved content of any type of document, without knowing its fields.
class _Content extends StatelessWidget {
  const _Content(this.value);

  final Object? value;

  /// IDs say nothing to a reader. The names are saved next to them.
  static bool _isId(String name) => name == 'id' || name.endsWith('_id');

  @override
  Widget build(BuildContext context) => switch (value) {
    null || '' => const Text('—'),
    true => const Text('Yes'),
    false => const Text('No'),
    final List<dynamic> list when list.isEmpty => const Text('—'),
    final List<dynamic> list => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, item) in list.indexed) ...[
          Text('${index + 1}.'),
          _indented(_Content(item)),
        ],
      ],
    ),
    final Map<String, dynamic> map => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final MapEntry(:key, :value) in map.entries)
          if (!_isId(key))
            if (value is List && value.isNotEmpty || value is Map) ...[
              Text('${words(key)}:'),
              _indented(_Content(value)),
            ] else
              Text('${words(key)}: ${_plain(value)}'),
      ],
    ),
    final other => Text('$other'),
  };

  static String _plain(Object? value) => switch (value) {
    null || '' => '—',
    final List<dynamic> _ => '—',
    true => 'Yes',
    false => 'No',
    _ => '$value',
  };
}
