import '../../documents/data/document.dart';

DateTime? _time(Object? value) =>
    value == null ? null : DateTime.parse(value as String);

/// One time that a document was sent for approval.
class ApprovalCycle {
  const ApprovalCycle({
    required this.number,
    required this.revision,
    required this.status,
    required this.requester,
    required this.startedAt,
    required this.workflow,
    required this.problems,
    required this.levels,
    required this.steps,
  });

  factory ApprovalCycle.fromJson(Map<String, dynamic> json) {
    final name = json['workflow_name'] as String?;
    return ApprovalCycle(
      number: json['cycle_no'] as int,
      revision: json['revision_no'] as int,
      status: json['status'] as String,
      requester: Person.fromJson(json['requester'] as Map<String, dynamic>),
      startedAt: DateTime.parse(json['started_at'] as String),
      workflow: name == null
          ? null
          : '$name, version ${json['workflow_version']}',
      problems: [
        for (final item in json['problems'] as List)
          (item as Map)['level_no'] == null
              ? item['reason'] as String
              : 'Level ${item['level_no']}: ${item['reason']}',
      ],
      levels: [
        for (final item in json['levels'] as List)
          ApprovalLevel.fromJson(item as Map<String, dynamic>),
      ],
      steps: [
        for (final item in json['entries'] as List)
          ApprovalStep.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  final int number;
  final int revision;
  final String status;
  final Person requester;
  final DateTime startedAt;
  final String? workflow;

  /// Why nobody can approve it, when the setup is wrong.
  final List<String> problems;
  final List<ApprovalLevel> levels;
  final List<ApprovalStep> steps;
}

class ApprovalLevel {
  const ApprovalLevel({
    required this.number,
    required this.name,
    required this.status,
    required this.completion,
    required this.minimum,
    required this.people,
  });

  factory ApprovalLevel.fromJson(Map<String, dynamic> json) => ApprovalLevel(
    number: json['level_no'] as int,
    name: json['name'] as String?,
    status: json['status'] as String,
    completion: json['completion'] as String,
    minimum: json['min_approvals'] as int?,
    people: [
      for (final item in json['tasks'] as List)
        ApproverLine.fromJson(item as Map<String, dynamic>),
    ],
  );

  final int number;
  final String? name;
  final String status;
  final String completion;
  final int? minimum;
  final List<ApproverLine> people;
}

/// What one approver did.
class ApproverLine {
  const ApproverLine({
    required this.name,
    required this.onBehalfOf,
    required this.status,
    required this.question,
    required this.answer,
    required this.remarks,
    required this.actedAt,
  });

  factory ApproverLine.fromJson(Map<String, dynamic> json) => ApproverLine(
    name: Person.fromJson(json['assignee'] as Map<String, dynamic>).name,
    onBehalfOf: Person.orNull(json['on_behalf_of'])?.name,
    status: json['status'] as String,
    question: json['question'] as String?,
    answer: json['answer'] as String?,
    remarks: json['remarks'] as String?,
    actedAt: _time(json['acted_at']),
  );

  final String name;
  final String? onBehalfOf;
  final String status;
  final String? question;
  final String? answer;
  final String? remarks;
  final DateTime? actedAt;
}

class ApprovalStep {
  const ApprovalStep({
    required this.action,
    required this.level,
    required this.actor,
    required this.onBehalfOf,
    required this.remarks,
    required this.at,
  });

  factory ApprovalStep.fromJson(Map<String, dynamic> json) => ApprovalStep(
    action: json['action'] as String,
    level: json['level_no'] as int?,
    actor: Person.orNull(json['actor'])?.name,
    onBehalfOf: Person.orNull(json['on_behalf_of'])?.name,
    remarks: json['remarks'] as String?,
    at: DateTime.parse(json['acted_at'] as String),
  );

  final String action;
  final int? level;
  final String? actor;
  final String? onBehalfOf;
  final String? remarks;
  final DateTime at;
}
