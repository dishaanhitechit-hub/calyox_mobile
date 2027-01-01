import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/authentication/auth_controller.dart';
import '../../../core/authentication/auth_state.dart';
import '../../../core/format/dates.dart';
import '../../../core/format/decimal.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/async_page.dart';
import '../../../core/widgets/common.dart';
import '../../approvals/providers/approval_providers.dart';
import '../../approvals/screens/approval_history.dart';
import '../../approvals/screens/task_panel.dart';
import '../../purchase_orders/data/purchase_order.dart';
import '../../purchase_orders/screens/order_content.dart';
import '../../requisitions/data/requisition.dart';
import '../../requisitions/screens/requisition_content.dart';
import '../data/document.dart';
import '../data/document_repository.dart';
import '../data/document_wording.dart';
import '../providers/document_providers.dart';
import 'action_screen.dart';
import 'document_files.dart';
import 'document_history.dart';

/// One document of any type and any company of this person.
class DocumentScreen extends ConsumerWidget {
  const DocumentScreen(this.document, {super.key});

  final DocumentRef document;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final record = ref.watch(documentProvider(document));
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(record.value?.document.number ?? 'Document'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Details'),
              Tab(text: 'Files'),
              Tab(text: 'Approval'),
              Tab(text: 'History'),
              Tab(text: 'Revisions'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            AsyncPage(
              value: record,
              onRefresh: () {
                ref.invalidate(documentTasksProvider(document));
                return ref.refresh(documentProvider(document).future);
              },
              slivers: (record) => [
                SliverToBoxAdapter(child: _Details(document, record)),
              ],
            ),
            DocumentFiles(
              document,
              canEdit: record.value?.document.actions.contains('edit') ?? false,
            ),
            ApprovalHistory(document),
            DocumentTimeline(document),
            DocumentRevisions(document),
          ],
        ),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details(this.location, this.record);

  final DocumentRef location;
  final DocumentRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final document = record.document;
    final auth = ref.watch(authControllerProvider);
    final company = auth is SignedIn && auth.me.memberships.length > 1
        ? auth.me.membershipIn(location.companyId)?.company.name
        : null;
    final department = document.departmentId == null
        ? null
        : ref
              .watch(
                departmentNameProvider((
                  companyId: location.companyId,
                  id: document.departmentId!,
                )),
              )
              .value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          describe(document),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: statusTag(document.status),
        ),
        const SizedBox(height: 16),
        TaskPanel(document: location, revision: document.revision),
        _Actions(location, document),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DetailRow('Number', document.number),
                DetailRow(
                  'Amount',
                  formatAmount(document.amount, document.currency),
                ),
                DetailRow('Company', company),
                DetailRow('Project', document.projectName),
                DetailRow('Department', department),
                ...switch (record) {
                  final Requisition own => requisitionDetails(own),
                  final PurchaseOrder own => orderDetails(own),
                  _ => const [],
                },
                DetailRow('Created by', document.createdBy.name),
                DetailRow('Created', formatDateTime(document.createdAt)),
                DetailRow('Last change', formatDateTime(document.updatedAt)),
                DetailRow('Revision', '${document.revision}'),
              ],
            ),
          ),
        ),
        ...switch (record) {
          final Requisition own => [RequisitionItems(own)],
          final PurchaseOrder own => [OrderItems(own, location.companyId)],
          _ => const [],
        },
      ],
    );
  }
}

/// The buttons that the server offers, as far as this app can do them.
class _Actions extends ConsumerWidget {
  const _Actions(this.location, this.document);

  final DocumentRef location;
  final Document document;

  static const _sending = 'It cannot be edited while it is being approved.';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRequisition = document.type == DocumentTypes.requisition;
    final isOrder = document.type == DocumentTypes.purchaseOrder;
    // Only these types have addresses for their actions.
    if (!isRequisition && !isOrder) return const SizedBox.shrink();
    final noun = isOrder ? 'order' : 'requisition';
    final may = document.actions.contains;

    void ask(
      String action, {
      required String title,
      required String hint,
      required String submit,
      required String done,
      String? reason,
    }) => askAndSend(
      context,
      DocumentAction(
        title: title,
        hint: hint,
        submit: submit,
        done: done,
        text: reason,
        danger: reason != null,
        send: (text, _) => ref
            .read(documentRepositoryProvider)
            .act(
              location,
              action,
              // The version on the page when the button was pressed.
              rowVersion: document.rowVersion,
              remarks: reason == null ? null : text,
            ),
      ),
    );

    final buttons = [
      if (may('submit'))
        FilledButton(
          onPressed: () => ask(
            'submit',
            title: 'Send for approval?',
            hint: _sending,
            submit: 'Send for approval',
            done: 'Sent for approval.',
          ),
          child: const Text('Send for approval'),
        ),
      if (may('resubmit'))
        FilledButton(
          onPressed: () => ask(
            'resubmit',
            title: 'Send for approval again?',
            hint: _sending,
            submit: 'Send again',
            done: 'Sent for approval again.',
          ),
          child: const Text('Send again'),
        ),
      if (may('issue'))
        FilledButton(
          onPressed: () => ask(
            'issue',
            title: 'Issue this order?',
            hint:
                'From now on this version counts as the one the supplier has. '
                'Nothing is sent to the supplier by the app.',
            submit: 'Issue',
            done: 'Purchase order issued.',
          ),
          child: const Text('Issue'),
        ),
      if (may('edit') && isRequisition)
        OutlinedButton(
          onPressed: () => context.push(Routes.editDocument(location)),
          child: const Text('Edit'),
        ),
      if (may('cancel'))
        OutlinedButton(
          onPressed: () => ask(
            'cancel',
            title: 'Cancel this $noun?',
            hint: 'This cannot be undone.',
            submit: 'Cancel $noun',
            done: isOrder
                ? 'Purchase order cancelled.'
                : 'Requisition cancelled.',
            reason: 'Reason',
          ),
          child: Text('Cancel $noun'),
        ),
    ];
    final onWeb = [
      if (may('convert')) 'Make a purchase order from this in the web app.',
      if (isOrder && (may('edit') || may('revise')))
        'Change this order in the web app.',
    ];
    if (buttons.isEmpty && onWeb.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          if (buttons.isNotEmpty)
            Wrap(spacing: 8, runSpacing: 8, children: buttons),
          for (final text in onWeb) Text(text),
        ],
      ),
    );
  }
}
