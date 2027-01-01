/// `PENDING_APPROVAL` and `pending_approval` become `Pending approval`.
String words(String name) {
  final text = name.replaceAll('_', ' ').trim().toLowerCase();
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

/// Where a wrong value is: `items.0.unit_price` becomes `Line 1, unit price`.
String describePath(String path) {
  final parts = <String>[];
  final names = path.split('.');
  for (final (index, name) in names.indexed) {
    final number = int.tryParse(name);
    if (number != null && parts.isNotEmpty) {
      parts.removeLast(); // the list's own name
      parts.add(
        '${names[index - 1] == 'items' ? 'line' : 'row'} ${number + 1}',
      );
    } else {
      parts.add(words(name.replaceFirst(RegExp(r'_id$'), '')).toLowerCase());
    }
  }
  return words(parts.join(', '));
}
