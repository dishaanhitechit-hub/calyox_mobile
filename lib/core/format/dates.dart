const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// For example `5 Jan 2026`.
String formatDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

/// For example `5 Jan 2026, 4:05 PM`, in the phone's own time zone.
String formatDateTime(DateTime moment) {
  final local = moment.toLocal();
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  final half = local.hour < 12 ? 'AM' : 'PM';
  return '${formatDate(local)}, $hour:$minute $half';
}

/// A calendar day as the server writes it, such as `2026-01-05`.
String toDay(DateTime date) =>
    '${date.year}-${'${date.month}'.padLeft(2, '0')}'
    '-${'${date.day}'.padLeft(2, '0')}';

String? formatDay(String? day) =>
    day == null ? null : formatDate(DateTime.parse(day));
