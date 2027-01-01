/// The parts that every type of document has.
class Person {
  const Person(this.id, this.name);

  factory Person.fromJson(Map<String, dynamic> json) =>
      Person(json['id'] as String, json['full_name'] as String);

  static Person? orNull(Object? json) =>
      json == null ? null : Person.fromJson(json as Map<String, dynamic>);

  final String id;
  final String name;
}

abstract final class DocumentTypes {
  static const requisition = 'REQUISITION';
  static const purchaseOrder = 'PURCHASE_ORDER';
}

/// Where a document is. The company is part of it, because an approval can
/// belong to another company than the selected one.
typedef DocumentRef = ({String companyId, String type, String id});

class Document {
  const Document({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.number,
    required this.title,
    required this.projectId,
    required this.projectName,
    required this.departmentId,
    required this.status,
    required this.revision,
    required this.amount,
    required this.currency,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    required this.rowVersion,
    required this.actions,
  });

  factory Document.fromJson(Map<String, dynamic> json) {
    final project = json['project'] as Map<String, dynamic>;
    return Document(
      id: json['id'] as String,
      type: json['doc_type'] as String,
      typeLabel: json['doc_type_label'] as String,
      number: json['doc_number'] as String,
      title: json['title'] as String?,
      projectId: project['id'] as String,
      projectName: project['name'] as String,
      departmentId: json['department_id'] as String?,
      status: json['status'] as String,
      revision: json['current_revision'] as int,
      amount: json['amount'] as String,
      currency: json['currency'] as String,
      createdBy: Person.fromJson(json['created_by'] as Map<String, dynamic>),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      rowVersion: json['row_version'] as int,
      // Only in the details of one document, not in lists.
      actions: {
        ...((json['available_actions'] as List?) ?? const []).cast<String>(),
      },
    );
  }

  final String id;
  final String type;
  final String typeLabel;
  final String number;
  final String? title;
  final String projectId;
  final String projectName;
  final String? departmentId;
  final String status;

  /// The version of the content. An approval names the one that was read.
  final int revision;
  final String amount;
  final String currency;
  final Person createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Sent with a change, so that nobody overwrites what they have not seen.
  final int rowVersion;

  /// What this person may do now. The buttons follow it exactly.
  final Set<String> actions;
}

/// A document with everything on it. Types with their own fields extend it.
class DocumentRecord {
  const DocumentRecord(this.document);

  final Document document;
}

/// One line of a list of documents.
class DocumentRow {
  const DocumentRow(this.document, {this.subtitle, this.priority});

  final Document document;
  final String? subtitle;
  final String? priority;
}

class TimelineEntry {
  const TimelineEntry({
    required this.id,
    required this.label,
    required this.detail,
    required this.actor,
    required this.at,
    required this.revision,
    required this.remarks,
  });

  factory TimelineEntry.fromJson(Map<String, dynamic> json) {
    final details = json['details'] as Map<String, dynamic>? ?? const {};
    // Details differ per event. These mean something to a reader.
    final detail = switch (details) {
      {'file_name': final String name} => name,
      {'purchase_order': final String number} => number,
      {'change_count': 1} => '1 change',
      {'change_count': final int count} => '$count changes',
      _ => null,
    };
    return TimelineEntry(
      id: json['id'] as int,
      label: json['label'] as String,
      detail: detail,
      actor: Person.orNull(json['actor'])?.name ?? 'System',
      at: DateTime.parse(json['occurred_at'] as String),
      revision: json['revision_no'] as int,
      remarks: json['remarks'] as String?,
    );
  }

  final int id;
  final String label;
  final String? detail;
  final String actor;
  final DateTime at;
  final int revision;
  final String? remarks;
}

class Revision {
  const Revision({
    required this.number,
    required this.savedBy,
    required this.savedAt,
    required this.changeCount,
    this.content = const {},
    this.changes = const [],
  });

  factory Revision.fromJson(Map<String, dynamic> json) => Revision(
    number: json['revision_no'] as int,
    savedBy: Person.fromJson(json['created_by'] as Map<String, dynamic>).name,
    savedAt: DateTime.parse(json['created_at'] as String),
    changeCount: json['change_count'] as int,
    content: json['snapshot'] as Map<String, dynamic>? ?? const {},
    changes: [
      for (final item in json['changes'] as List? ?? const [])
        (
          path: (item as Map)['path'] as String,
          before: item['before'] as Object?,
          after: item['after'] as Object?,
        ),
    ],
  );

  final int number;
  final String savedBy;
  final DateTime savedAt;
  final int changeCount;

  /// Only when one revision is asked for.
  final Map<String, dynamic> content;
  final List<({String path, Object? before, Object? after})> changes;
}

class Attachment {
  const Attachment({
    required this.id,
    required this.name,
    required this.contentType,
    required this.size,
    required this.addedBy,
    required this.addedAt,
  });

  factory Attachment.fromJson(Map<String, dynamic> json) => Attachment(
    id: json['id'] as String,
    name: json['file_name'] as String,
    contentType: json['content_type'] as String,
    size: json['size'] as int,
    addedBy: Person.fromJson(json['uploaded_by'] as Map<String, dynamic>).name,
    addedAt: DateTime.parse(json['created_at'] as String),
  );

  final String id;
  final String name;
  final String contentType;
  final int size;
  final String addedBy;
  final DateTime addedAt;

  bool get isImage => contentType.startsWith('image/');

  String get sizeText => size < 1024
      ? '$size bytes'
      : size < 1024 * 1024
      ? '${(size / 1024).round()} KB'
      : '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
}
