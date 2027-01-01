import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../format/dates.dart';
import '../network/paged.dart';
import 'async_page.dart';
import 'search_box.dart';
import 'state_views.dart';

/// Something to choose from a list of the server.
class Choice {
  const Choice(this.id, this.label, {this.hint, this.data});

  final String id;
  final String label;
  final String? hint;

  /// The whole record, when choosing it also fills in other fields.
  final Object? data;
}

typedef LoadChoices = Future<Paged<Choice>> Function(String search);

/// Opens a searchable list. Null when the person goes back.
Future<Choice?> choose(
  BuildContext context, {
  required String title,
  required LoadChoices load,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _ChoiceScreen(title: title, load: load),
  ),
);

class _ChoiceScreen extends StatefulWidget {
  const _ChoiceScreen({required this.title, required this.load});

  final String title;
  final LoadChoices load;

  @override
  State<_ChoiceScreen> createState() => _ChoiceScreenState();
}

class _ChoiceScreenState extends State<_ChoiceScreen> {
  AsyncValue<Paged<Choice>> _found = const AsyncLoading();
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final search = _search;
    final found = await AsyncValue.guard(() => widget.load(search));
    // The answer to an earlier text can arrive last.
    if (mounted && search == _search) setState(() => _found = found);
  }

  void _searchFor(String text) {
    setState(() {
      _search = text;
      _found = const AsyncLoading();
    });
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: Column(
      children: [
        SearchBox(hint: 'Search', onSearch: _searchFor),
        Expanded(
          child: AsyncPage(
            value: _found,
            onRefresh: _load,
            slivers: (found) => [
              if (found.items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessageView(
                    icon: Icons.search_off,
                    title: 'Nothing found',
                  ),
                )
              else
                SliverList.builder(
                  itemCount: found.items.length,
                  itemBuilder: (_, index) {
                    final item = found.items[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.label),
                      subtitle: item.hint == null ? null : Text(item.hint!),
                      onTap: () => Navigator.pop(context, item),
                    );
                  },
                ),
              if (found.hasMore)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('There are more. Search to find them.'),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// A form field that opens a searchable list.
class ChoiceField extends StatelessWidget {
  const ChoiceField({
    required this.label,
    required this.value,
    required this.load,
    required this.onChanged,
    this.validator,
    this.helper,
    this.optional = false,
    this.enabled = true,
    super.key,
  });

  final String label;
  final Choice? value;
  final LoadChoices load;
  final ValueChanged<Choice?> onChanged;

  /// Gets the ID of the choice.
  final FormFieldValidator<String>? validator;
  final String? helper;

  /// Shows a button to remove the choice.
  final bool optional;
  final bool enabled;

  @override
  Widget build(BuildContext context) => _TapField(
    label: label,
    text: value?.label,
    helper: helper,
    icon: Icons.arrow_drop_down,
    enabled: enabled,
    validator: () => validator?.call(value?.id),
    onClear: optional && value != null ? () => onChanged(null) : null,
    onTap: () async {
      final chosen = await choose(context, title: label, load: load);
      if (chosen != null) onChanged(chosen);
    },
  );
}

/// A form field for a calendar day, kept as `2026-01-05`.
class DayField extends StatelessWidget {
  const DayField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.validator,
    this.helper,
    this.optional = false,
    super.key,
  });

  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;
  final FormFieldValidator<String>? validator;
  final String? helper;
  final bool optional;

  @override
  Widget build(BuildContext context) => _TapField(
    label: label,
    text: formatDay(value),
    helper: helper,
    icon: Icons.calendar_today_outlined,
    validator: () => validator?.call(value),
    onClear: optional && value != null ? () => onChanged(null) : null,
    onTap: () async {
      final now = DateTime.now();
      final day = await showDatePicker(
        context: context,
        initialDate: value == null ? now : DateTime.parse(value!),
        firstDate: DateTime(now.year - 5),
        lastDate: DateTime(now.year + 10),
      );
      if (day != null) onChanged(toDay(day));
    },
  );
}

/// Looks like a text field, but opens something when tapped.
class _TapField extends StatelessWidget {
  const _TapField({
    required this.label,
    required this.text,
    required this.icon,
    required this.validator,
    required this.onTap,
    this.helper,
    this.onClear,
    this.enabled = true,
  });

  final String label;
  final String? text;
  final String? helper;
  final IconData icon;
  final String? Function() validator;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final bool enabled;

  @override
  Widget build(BuildContext context) => FormField<void>(
    // The value lives in the screen, so check again whenever it changes.
    key: ValueKey((label, text)),
    validator: (_) => validator(),
    builder: (field) => Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: enabled ? onTap : null,
        child: InputDecorator(
          isEmpty: text == null,
          decoration: InputDecoration(
            labelText: label,
            helperText: helper,
            errorText: field.errorText,
            enabled: enabled,
            suffixIcon: onClear == null
                ? Icon(icon)
                : IconButton(
                    tooltip: 'Remove $label',
                    icon: const Icon(Icons.close),
                    onPressed: onClear,
                  ),
          ),
          child: text == null ? null : Text(text!),
        ),
      ),
    ),
  );
}

/// One of a few fixed values.
class FixedChoiceField<T> extends StatelessWidget {
  const FixedChoiceField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
  });

  final String label;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final MapEntry(:key, :value) in options.entries)
        DropdownMenuItem(value: key, child: Text(value)),
    ],
    onChanged: (chosen) => onChanged(chosen as T),
  );
}
