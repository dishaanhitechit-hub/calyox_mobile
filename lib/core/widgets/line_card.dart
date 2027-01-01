import 'package:flutter/material.dart';

/// One line of a document: a product with its amount.
class LineCard extends StatelessWidget {
  const LineCard({
    required this.title,
    required this.amount,
    required this.lines,
    this.error,
    this.actions = const [],
    this.onTap,
    super.key,
  });

  final String title;
  final String amount;
  final List<String> lines;
  final String? error;
  final List<Widget> actions;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              for (final line in lines)
                if (line.isNotEmpty)
                  Text(line, style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Text(
                amount,
                textAlign: TextAlign.end,
                style: theme.textTheme.titleSmall,
              ),
              if (error case final error?)
                Text(error, style: TextStyle(color: theme.colorScheme.error)),
              if (actions.isNotEmpty) Wrap(spacing: 8, children: actions),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sums below the lines. The last one is the most important.
class Totals extends StatelessWidget {
  const Totals(this.rows, {this.note, super.key});

  final List<(String, String)> rows;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          for (final (index, (label, amount)) in rows.indexed)
            MergeSemantics(
              child: DefaultTextStyle.merge(
                style: index == rows.length - 1
                    ? theme.textTheme.titleMedium
                    : null,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 16,
                  children: [Text(label), Text(amount)],
                ),
              ),
            ),
          if (note case final note?)
            Text(note, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
