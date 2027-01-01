import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../documents/data/document.dart';
import '../../documents/data/document_repository.dart';
import '../data/requisition.dart';
import '../data/requisition_repository.dart';

typedef EditableRequisition = ({
  Requisition requisition,
  String? departmentName,
});

/// Loaded fresh when the form opens. It does not follow later changes, so that
/// nothing replaces what the person is typing. The server notices when the
/// form is out of date.
final editableRequisitionProvider = FutureProvider.autoDispose
    .family<EditableRequisition, DocumentRef>((ref, document) async {
      final requisition = await ref
          .watch(requisitionRepositoryProvider)
          .get(document);
      final departmentId = requisition.document.departmentId;
      return (
        requisition: requisition,
        departmentName: departmentId == null
            ? null
            : await ref
                  .watch(documentRepositoryProvider)
                  .departmentName(document.companyId, departmentId),
      );
    });
