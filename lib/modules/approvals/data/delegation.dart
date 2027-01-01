import '../../../core/widgets/common.dart';
import '../../documents/data/document.dart';

/// Cover while someone is away.
class Delegation {
  const Delegation({
    required this.id,
    required this.approver,
    required this.colleague,
    required this.type,
    required this.projectId,
    required this.firstDay,
    required this.lastDay,
    required this.reason,
    required this.endedEarly,
  });

  factory Delegation.fromJson(Map<String, dynamic> json) => Delegation(
    id: json['id'] as String,
    approver: Person.fromJson(json['delegator'] as Map<String, dynamic>),
    colleague: Person.fromJson(json['delegate'] as Map<String, dynamic>),
    type: json['doc_type'] as String?,
    projectId: json['project_id'] as String?,
    firstDay: json['starts_on'] as String,
    lastDay: json['ends_on'] as String,
    reason: json['reason'] as String?,
    endedEarly: json['ended_at'] != null,
  );

  final String id;
  final Person approver;
  final Person colleague;

  /// Null: all documents.
  final String? type;

  /// Null: all projects.
  final String? projectId;

  /// Days such as `2026-01-05`, which can be compared as text.
  final String firstDay;
  final String lastDay;
  final String? reason;
  final bool endedEarly;

  bool isOpen(String today) => !endedEarly && lastDay.compareTo(today) >= 0;

  Tag tag(String today) => endedEarly
      ? const Tag('Ended early')
      : lastDay.compareTo(today) < 0
      ? const Tag('Over')
      : firstDay.compareTo(today) > 0
      ? const Tag('Planned', tone: Tone.waiting)
      : const Tag('Active', tone: Tone.good);
}
