import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paged.dart';
import '../../../core/network/paged_notifier.dart';
import '../../documents/data/document.dart';
import '../../documents/providers/document_providers.dart';
import '../data/approval_cycle.dart';
import '../data/approval_repository.dart';
import '../data/approval_task.dart';
import '../data/delegation.dart';

/// Everything waiting for one person, from all their companies.
final inboxProvider = AsyncNotifierProvider.autoDispose
    .family<InboxNotifier, PagedList<ApprovalTask>, String>(
      (userId) => InboxNotifier(),
    );

class InboxNotifier extends PagedNotifier<ApprovalTask> {
  @override
  Future<PagedList<ApprovalTask>> build() {
    ref.watch(documentChangesProvider);
    return loadFirst();
  }

  @override
  Future<Paged<ApprovalTask>> fetch(int page) =>
      ref.read(approvalRepositoryProvider).inbox(page);

  @override
  String idOf(ApprovalTask item) => item.id;
}

/// The number on the menu, for one person.
final inboxCountProvider = FutureProvider.autoDispose.family<int, String>((
  ref,
  userId,
) {
  ref.watch(documentChangesProvider);
  return ref.watch(approvalRepositoryProvider).inboxCount();
});

final documentTasksProvider = FutureProvider.autoDispose
    .family<List<ApprovalTask>, DocumentRef>((ref, document) {
      ref.watch(documentChangesProvider);
      return ref.watch(approvalRepositoryProvider).tasksOf(document);
    });

final cyclesProvider = FutureProvider.autoDispose
    .family<List<ApprovalCycle>, DocumentRef>((ref, document) {
      ref.watch(documentChangesProvider);
      return ref.watch(approvalRepositoryProvider).cycles(document);
    });

/// Cover given by or to one person in one company.
final delegationsProvider = AsyncNotifierProvider.autoDispose
    .family<DelegationsNotifier, PagedList<Delegation>, String>(
      DelegationsNotifier.new,
    );

class DelegationsNotifier extends PagedNotifier<Delegation> {
  DelegationsNotifier(this.companyId);

  final String companyId;

  @override
  Future<PagedList<Delegation>> build() => loadFirst();

  @override
  Future<Paged<Delegation>> fetch(int page) =>
      ref.read(approvalRepositoryProvider).delegations(companyId, page);

  @override
  String idOf(Delegation item) => item.id;
}
