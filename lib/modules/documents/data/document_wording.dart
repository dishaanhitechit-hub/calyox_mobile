import '../../../core/format/words.dart';
import '../../../core/widgets/common.dart';
import 'document.dart';

/// The lists of the Documents screen.
enum DocumentKind {
  all('All', 'Search number or title', _common),
  requisitions('Requisitions', 'Search number or purpose', [
    ..._common,
    'PARTIALLY_CONVERTED',
    'FULLY_CONVERTED',
  ]),
  purchaseOrders('Purchase orders', 'Search number or supplier', [
    ..._common,
    'ISSUED',
    'REVISING',
  ]);

  const DocumentKind(this.label, this.searchHint, this._statuses);

  static const _common = [
    'DRAFT',
    'SUBMITTED',
    'PENDING_APPROVAL',
    'PARTIALLY_APPROVED',
    'APPROVED',
    'RETURNED',
    'REJECTED',
    'CANCELLED',
  ];

  final String label;
  final String searchHint;
  final List<String> _statuses;

  /// For the status filter.
  Map<String, String> get statuses => {
    for (final status
        in this == all
            ? {...requisitions._statuses, ...purchaseOrders._statuses}
            : _statuses)
      status: statusWords(status),
  };
}

const priorities = {
  'LOW': 'Low',
  'NORMAL': 'Normal',
  'HIGH': 'High',
  'URGENT': 'Urgent',
};

String statusWords(String status) => switch (status) {
  'SUBMITTED' => 'Waiting: no approver found',
  'PARTIALLY_CONVERTED' => 'Partly ordered',
  'FULLY_CONVERTED' => 'Fully ordered',
  'REVISING' => 'Being changed',
  _ => words(status),
};

Tag statusTag(String status) => Tag(
  statusWords(status),
  tone: switch (status) {
    'APPROVED' ||
    'ISSUED' ||
    'PARTIALLY_CONVERTED' ||
    'FULLY_CONVERTED' => Tone.good,
    'PENDING_APPROVAL' || 'PARTIALLY_APPROVED' || 'REVISING' => Tone.waiting,
    'RETURNED' || 'SUBMITTED' => Tone.warning,
    'REJECTED' => Tone.bad,
    _ => Tone.plain,
  },
);

/// `items[2].unit_price` becomes `Items 2 › Unit price`.
String pathWords(String path) => path
    .split('.')
    .map(
      (part) => words(
        part.replaceAllMapped(RegExp(r'\[(\d+)\]'), (match) => ' ${match[1]}'),
      ),
    )
    .join(' › ');

String describe(Document document) =>
    [document.typeLabel, ?document.title].join(' · ');
