import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged.dart';
import '../../purchase_orders/data/purchase_order.dart';
import '../../requisitions/data/requisition.dart';
import 'document.dart';
import 'document_wording.dart';

/// What the list of documents shows. Two equal queries are the same list.
typedef DocumentQuery = ({
  String companyId,
  DocumentKind kind,
  String search,
  String? type,
  String? status,
  String? projectId,
  String? priority,
  bool mine,
});

class DocumentRepository {
  const DocumentRepository(this._api);

  final ApiClient _api;

  static String _path(DocumentRef ref) => '/api/documents/${ref.id}';

  /// Each type has its own address, with its own fields.
  static String recordPath(DocumentRef ref) => switch (ref.type) {
    DocumentTypes.requisition => '/api/requisitions/${ref.id}',
    DocumentTypes.purchaseOrder => '/api/purchase-orders/${ref.id}',
    _ => _path(ref),
  };

  Future<Paged<DocumentRow>> list(DocumentQuery query, int page) =>
      _api.getPage(
        switch (query.kind) {
          DocumentKind.all => '/api/documents',
          DocumentKind.requisitions => '/api/requisitions',
          DocumentKind.purchaseOrders => '/api/purchase-orders',
        },
        (json) => _row(query.kind, json),
        page: page,
        companyId: query.companyId,
        query: {
          'q': query.search,
          'doc_type': query.type,
          'status': query.status,
          'project_id': query.projectId,
          'priority': query.priority,
          'mine': query.mine,
        },
      );

  static DocumentRow _row(DocumentKind kind, Json json) {
    if (kind == DocumentKind.all) {
      final document = Document.fromJson(json);
      return DocumentRow(document, subtitle: describe(document));
    }
    final document = Document.fromJson(json['document'] as Json);
    return DocumentRow(
      document,
      // For an order the title is the supplier.
      subtitle: document.title,
      priority: json['priority'] as String?,
    );
  }

  Future<DocumentRecord> get(DocumentRef ref) =>
      _api.get(recordPath(ref), switch (ref.type) {
        DocumentTypes.requisition => Requisition.fromJson,
        DocumentTypes.purchaseOrder => PurchaseOrder.fromJson,
        _ => (json) => DocumentRecord(Document.fromJson(json)),
      }, companyId: ref.companyId);

  /// submit, resubmit, cancel or issue.
  Future<void> act(
    DocumentRef ref,
    String action, {
    required int rowVersion,
    String? remarks,
  }) => _api.post(
    '${recordPath(ref)}/$action',
    companyId: ref.companyId,
    body: {'row_version': rowVersion, 'remarks': ?remarks},
  );

  Future<List<({String code, String label})>> types(String companyId) =>
      _api.getList(
        '/api/documents/types',
        (json) =>
            (code: json['code'] as String, label: json['label'] as String),
        companyId: companyId,
      );

  /// Oldest first.
  Future<Paged<TimelineEntry>> timeline(DocumentRef ref, int page) =>
      _api.getPage(
        '${_path(ref)}/history',
        TimelineEntry.fromJson,
        page: page,
        companyId: ref.companyId,
      );

  /// Newest first.
  Future<Paged<Revision>> revisions(DocumentRef ref, int page) => _api.getPage(
    '${_path(ref)}/revisions',
    Revision.fromJson,
    page: page,
    companyId: ref.companyId,
  );

  Future<Revision> revision(DocumentRef ref, int number) => _api.get(
    '${_path(ref)}/revisions/$number',
    Revision.fromJson,
    companyId: ref.companyId,
  );

  Future<List<Attachment>> attachments(DocumentRef ref) => _api.getList(
    '${_path(ref)}/attachments',
    Attachment.fromJson,
    companyId: ref.companyId,
  );

  Future<void> addAttachment(DocumentRef ref, String filePath, String name) =>
      _api.upload(
        '${_path(ref)}/attachments',
        filePath: filePath,
        fileName: name,
        companyId: ref.companyId,
      );

  Future<Uint8List> download(DocumentRef ref, Attachment file) => _api.download(
    '${_path(ref)}/attachments/${file.id}',
    companyId: ref.companyId,
  );

  Future<void> removeAttachment(DocumentRef ref, Attachment file) => _api
      .delete('${_path(ref)}/attachments/${file.id}', companyId: ref.companyId);

  Future<String> departmentName(String companyId, String id) => _api.get(
    '/api/departments/$id',
    (json) => json['name'] as String,
    companyId: companyId,
  );
}

final documentRepositoryProvider = Provider(
  (ref) => DocumentRepository(ref.watch(apiClientProvider)),
);
