import '../../documents/data/document.dart';

/// Something waiting for a decision or an answer.
class ApprovalTask {
  const ApprovalTask({
    required this.id,
    required this.status,
    required this.levelNo,
    required this.levelName,
    required this.levelCount,
    required this.assignee,
    required this.onBehalfOf,
    required this.requester,
    required this.question,
    required this.answer,
    required this.assignedAt,
    required this.dueAt,
    required this.remarksRequired,
    required this.actions,
    required this.document,
    required this.number,
    required this.title,
    required this.projectName,
    required this.amount,
    required this.currency,
  });

  factory ApprovalTask.fromJson(Map<String, dynamic> json) {
    final document = json['document'] as Map<String, dynamic>;
    final title = document['title'] as String?;
    final dueAt = json['due_at'] as String?;
    return ApprovalTask(
      id: json['id'] as String,
      status: json['status'] as String,
      levelNo: json['level_no'] as int,
      levelName: json['level_name'] as String?,
      levelCount: json['level_count'] as int,
      assignee: Person.fromJson(json['assignee'] as Map<String, dynamic>),
      onBehalfOf: Person.orNull(json['on_behalf_of']),
      requester: Person.fromJson(json['requester'] as Map<String, dynamic>),
      question: json['question'] as String?,
      answer: json['answer'] as String?,
      assignedAt: DateTime.parse(json['assigned_at'] as String),
      dueAt: dueAt == null ? null : DateTime.parse(dueAt),
      remarksRequired: json['remarks_required'] as bool,
      actions: (json['available_actions'] as List).cast<String>(),
      document: (
        companyId: document['company_id'] as String,
        type: document['doc_type'] as String,
        id: document['id'] as String,
      ),
      number: document['doc_number'] as String,
      title: [document['doc_type_label'] as String, ?title].join(' · '),
      projectName: (document['project'] as Map)['name'] as String,
      amount: document['amount'] as String?,
      currency: document['currency'] as String,
    );
  }

  final String id;
  final String status;
  final int levelNo;
  final String? levelName;
  final int levelCount;
  final Person assignee;
  final Person? onBehalfOf;
  final Person requester;
  final String? question;
  final String? answer;
  final DateTime assignedAt;
  final DateTime? dueAt;
  final bool remarksRequired;

  /// What this person may do now. The buttons follow it exactly.
  final List<String> actions;
  final DocumentRef document;
  final String number;
  final String title;
  final String projectName;

  /// Null when the person may not see the document itself.
  final String? amount;
  final String currency;

  bool get needsAnswer => actions.contains(answerAction);

  static const answerAction = 'clarification-reply';
}
