import 'package:flutter/material.dart';

/// Filters in a row above a list. The row scrolls sideways when it is full.
class FilterRow extends StatelessWidget {
  const FilterRow({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Row(spacing: 8, children: children),
  );
}

/// A filter that is on or off.
class ToggleFilter extends StatelessWidget {
  const ToggleFilter({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) =>
      FilterChip(label: Text(label), selected: value, onSelected: onChanged);
}

/// A filter with several values. [pick] asks for one; the cross removes it.
class PickFilter extends StatelessWidget {
  const PickFilter({
    required this.label,
    required this.chosen,
    required this.pick,
    required this.onClear,
    super.key,
  });

  final String label;

  /// The name of the chosen value.
  final String? chosen;
  final VoidCallback pick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(chosen ?? label),
    selected: chosen != null,
    showCheckmark: false,
    onSelected: (_) => pick(),
    onDeleted: chosen == null ? null : onClear,
    deleteButtonTooltipMessage: 'Remove the filter $label',
  );
}

/// Asks for one of a few fixed values.
Future<T?> pickFixed<T>(
  BuildContext context, {
  required String title,
  required Map<T, String> options,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  useRootNavigator: true,
  showDragHandle: true,
  builder: (context) => ListView(
    shrinkWrap: true,
    padding: const EdgeInsets.only(bottom: 16),
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      for (final MapEntry(:key, :value) in options.entries)
        ListTile(title: Text(value), onTap: () => Navigator.pop(context, key)),
    ],
  ),
);
