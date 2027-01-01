import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged.dart';
import '../../../core/widgets/choice_fields.dart';
import '../../documents/data/document.dart';
import 'approval_cycle.dart';
import 'approval_task.dart';
import 'delegation.dart';

/// The server finds the company of a task by itself, so the inbox and the
/// decisions work for every company of the person.
class ApprovalRepository {
  const ApprovalRepository(this._api);

  final ApiClient _api;

  Future<Paged<ApprovalTask>> inbox(int page) =>
      _api.getPage('/api/approvals/inbox', ApprovalTask.fromJson, page: page);

  Future<int> inboxCount() async => (await _api.getPage(
    '/api/approvals/inbox',
    (json) => json,
    query: {'page_size': 1},
  )).total;

  /// What this person can do or answer about one document, newest first.
  Future<List<ApprovalTask>> tasksOf(DocumentRef document) async {
    final page = await _api.getPage(
      '/api/approvals/tasks',
      ApprovalTask.fromJson,
      query: {'document_id': document.id},
      companyId: document.companyId,
    );
    return page.items;
  }

  /// [revision] is the version of the document that the person has read.
  Future<void> act(
    ApprovalTask task,
    String action, {
    required int revision,
    required String remarks,
    String? userId,
  }) => _api.post(
    '/api/approvals/tasks/${task.id}/$action',
    companyId: task.document.companyId,
    body: {
      if (action != ApprovalTask.answerAction) 'revision_no': revision,
      'remarks': remarks.isEmpty ? null : remarks,
      'user_id': ?userId,
    },
  );

  Future<Paged<Choice>> candidates(ApprovalTask task, String search) async {
    final people = await _api.getList(
      '/api/approvals/tasks/${task.id}/candidates',
      _person,
      query: {'q': search},
      companyId: task.document.companyId,
    );
    return Paged(
      items: people,
      page: 1,
      pageSize: people.length,
      total: people.length,
    );
  }

  Future<List<ApprovalCycle>> cycles(DocumentRef document) => _api.getList(
    '/api/approvals/history',
    ApprovalCycle.fromJson,
    query: {'document_id': document.id},
    companyId: document.companyId,
  );

  Future<Paged<Choice>> colleagues(String companyId, String search) =>
      _api.getPage(
        '/api/approvals/colleagues',
        _person,
        query: {'q': search},
        companyId: companyId,
      );

  Future<Paged<Delegation>> delegations(String companyId, int page) =>
      _api.getPage(
        '/api/approvals/delegations',
        Delegation.fromJson,
        page: page,
        companyId: companyId,
      );

  Future<void> addDelegation(String companyId, Json body) =>
      _api.post('/api/approvals/delegations', body: body, companyId: companyId);

  Future<void> endDelegation(String companyId, String id) =>
      _api.delete('/api/approvals/delegations/$id', companyId: companyId);

  static Choice _person(Json json) => Choice(
    json['id'] as String,
    json['full_name'] as String,
    hint: [
      ?json['job_title'] as String?,
      ?json['department_name'] as String?,
    ].join(' · ').nullIfEmpty,
  );
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}

final approvalRepositoryProvider = Provider(
  (ref) => ApprovalRepository(ref.watch(apiClientProvider)),
);
