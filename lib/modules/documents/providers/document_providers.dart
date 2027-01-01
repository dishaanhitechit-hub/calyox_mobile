import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paged.dart';
import '../../../core/network/paged_notifier.dart';
import '../data/document.dart';
import '../data/document_repository.dart';

/// Counts changes to documents. An approval changes the inbox, the document,
/// its history and every list, so everything about documents watches this and
/// loads again after a change.
final documentChangesProvider = NotifierProvider<DocumentChanges, int>(
  DocumentChanges.new,
);

class DocumentChanges extends Notifier<int> {
  @override
  int build() => 0;

  void changed() => state++;
}

final documentListProvider = AsyncNotifierProvider.autoDispose
    .family<DocumentListNotifier, PagedList<DocumentRow>, DocumentQuery>(
      DocumentListNotifier.new,
    );

class DocumentListNotifier extends PagedNotifier<DocumentRow> {
  DocumentListNotifier(this.query);

  final DocumentQuery query;

  @override
  Future<PagedList<DocumentRow>> build() {
    ref.watch(documentChangesProvider);
    return loadFirst();
  }

  @override
  Future<Paged<DocumentRow>> fetch(int page) =>
      ref.read(documentRepositoryProvider).list(query, page);

  @override
  String idOf(DocumentRow item) => item.document.id;
}

final documentProvider = FutureProvider.autoDispose
    .family<DocumentRecord, DocumentRef>((ref, document) {
      ref.watch(documentChangesProvider);
      return ref.watch(documentRepositoryProvider).get(document);
    });

final timelineProvider = AsyncNotifierProvider.autoDispose
    .family<TimelineNotifier, PagedList<TimelineEntry>, DocumentRef>(
      TimelineNotifier.new,
    );

class TimelineNotifier extends PagedNotifier<TimelineEntry> {
  TimelineNotifier(this.document);

  final DocumentRef document;

  @override
  Future<PagedList<TimelineEntry>> build() {
    ref.watch(documentChangesProvider);
    return loadFirst();
  }

  @override
  Future<Paged<TimelineEntry>> fetch(int page) =>
      ref.read(documentRepositoryProvider).timeline(document, page);

  @override
  String idOf(TimelineEntry item) => '${item.id}';
}

final revisionsProvider = AsyncNotifierProvider.autoDispose
    .family<RevisionsNotifier, PagedList<Revision>, DocumentRef>(
      RevisionsNotifier.new,
    );

class RevisionsNotifier extends PagedNotifier<Revision> {
  RevisionsNotifier(this.document);

  final DocumentRef document;

  @override
  Future<PagedList<Revision>> build() {
    ref.watch(documentChangesProvider);
    return loadFirst();
  }

  @override
  Future<Paged<Revision>> fetch(int page) =>
      ref.read(documentRepositoryProvider).revisions(document, page);

  @override
  String idOf(Revision item) => '${item.number}';
}

final revisionProvider = FutureProvider.autoDispose
    .family<Revision, ({DocumentRef document, int number})>(
      (ref, wanted) => ref
          .watch(documentRepositoryProvider)
          .revision(wanted.document, wanted.number),
    );

final attachmentsProvider = FutureProvider.autoDispose
    .family<List<Attachment>, DocumentRef>((ref, document) {
      ref.watch(documentChangesProvider);
      return ref.watch(documentRepositoryProvider).attachments(document);
    });

/// Names per code, in one company.
final documentTypesProvider = FutureProvider.autoDispose
    .family<Map<String, String>, String>(
      (ref, companyId) async => {
        for (final type
            in await ref.watch(documentRepositoryProvider).types(companyId))
          type.code: type.label,
      },
    );

final departmentNameProvider = FutureProvider.autoDispose
    .family<String, ({String companyId, String id})>(
      (ref, department) => ref
          .watch(documentRepositoryProvider)
          .departmentName(department.companyId, department.id),
    );
