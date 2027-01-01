import 'fake_server.dart';

/// Sample answers, copied from the real backend and shortened.
const _person = {'id': 'u9', 'full_name': 'Esha Engineer'};

Map<String, Object?> document({
  String id = 'd1',
  String type = 'REQUISITION',
  String status = 'PENDING_APPROVAL',
  int revision = 1,
  int rowVersion = 5,
  List<String>? actions,
}) => {
  'id': id,
  'doc_type': type,
  'doc_type_label': type == 'REQUISITION'
      ? 'Material Requisition'
      : 'Purchase Order',
  'doc_number': '$type/$id',
  'title': 'Roof slab',
  'module': 'x',
  'project': {'id': 'p1', 'code': 'P1', 'name': 'Tower'},
  'department_id': null,
  'status': status,
  'current_revision': revision,
  'amount': '35872.00',
  'currency': 'INR',
  'created_by': _person,
  'created_at': '2026-12-30T06:48:50+00:00',
  'updated_at': '2026-12-30T06:48:50+00:00',
  'row_version': rowVersion,
  'available_actions': ?actions,
};

Map<String, Object?> requisition({
  String quantity = '80.000',
  Map<String, Object?>? doc,
}) => {
  'document': doc ?? document(actions: []),
  'requisition_date': '2026-12-30',
  'required_date': '2027-01-09',
  'priority': 'NORMAL',
  'purpose': 'Roof slab',
  'remarks': null,
  'cost_centre': {'id': 'c1', 'code': 'CIV', 'name': 'Civil'},
  'subtotal': '30400.00',
  'tax_amount': '5472.00',
  'total': '35872.00',
  'items': [
    {
      'id': 'i1',
      'line_no': 1,
      'product_id': 'cement',
      'product_code': 'CEMENT',
      'product_name': 'Cement',
      'description': null,
      'specification': null,
      'unit_id': 'bag',
      'unit_code': 'BAG',
      'quantity': quantity,
      'est_unit_price': '380.00',
      'tax_rate': '18.00',
      'ordered_quantity': '0.000',
      'balance': quantity,
      'subtotal': '30400.00',
      'tax_amount': '5472.00',
      'total': '35872.00',
    },
  ],
};

Map<String, Object?> order() => {
  'document': document(id: 'o1', type: 'PURCHASE_ORDER', actions: []),
  'supplier': {'id': 's1', 'code': 'S1', 'name': 'Shree Cement', 'gstin': null},
  'supplier_state': '19',
  'place_of_supply': '19',
  'order_date': '2026-12-30',
  'expected_delivery': null,
  'payment_terms': '30 days',
  'delivery_terms': null,
  'delivery_address': null,
  'remarks': null,
  'issued_at': null,
  'issued_revision_no': null,
  'taxable': '22500.00',
  'cgst': '2025.00',
  'sgst': '2025.00',
  'igst': '0.00',
  'total': '26550.00',
  'items': [
    {
      'product_code': 'CEMENT',
      'product_name': 'Cement',
      'description': null,
      'specification': null,
      'unit_code': 'BAG',
      'quantity': '60.000',
      'issued_quantity': null,
      'unit_price': '375.00',
      'discount': '0.00',
      'gst_rate': '18.00',
      'total': '26550.00',
      'requisition_id': 'd1',
      'requisition_number': 'REQ/1',
    },
  ],
};

Map<String, Object?> task({
  String id = 't1',
  String companyId = 'a',
  String status = 'PENDING',
  String? question,
  List<String> actions = const [
    'approve',
    'reject',
    'return',
    'clarification',
    'delegate',
  ],
}) => {
  'id': id,
  'status': status,
  'level_no': 1,
  'level_name': null,
  'level_count': 2,
  'assignee': {'id': 'u1', 'full_name': 'Ravi Sen'},
  'on_behalf_of': null,
  'requester': _person,
  'question': question,
  'answer': null,
  'remarks': null,
  'assigned_at': '2026-12-30T06:48:50+00:00',
  'due_at': null,
  'acted_at': null,
  'remarks_required': false,
  'available_actions': actions,
  'document': {...document(), 'company_id': companyId},
};

Map<String, Object?> timelineEntry(int id, String label) => {
  'id': id,
  'label': label,
  'details': {'change_count': 2},
  'actor': null,
  'occurred_at': '2026-12-30T06:48:50+00:00',
  'revision_no': 1,
  'remarks': 'Reduce to 90',
};

Map<String, Object?> revision(int number, {bool full = false}) => {
  'revision_no': number,
  'created_at': '2026-12-30T06:48:50+00:00',
  'created_by': _person,
  'change_count': number - 1,
  if (full) ...{
    'snapshot': {
      'purpose': 'Roof slab',
      'cost_centre_id': 'hidden',
      'items': [
        {'id': 'hidden', 'quantity': '90'},
      ],
    },
    'changes': [
      {'path': 'items[1].quantity', 'before': '100', 'after': '90'},
    ],
  },
};

Map<String, Object?> cycle() => {
  'instance_id': 'n1',
  'cycle_no': 1,
  'revision_no': 1,
  'status': 'RETURNED',
  'current_level': 1,
  'workflow_name': 'Standard',
  'workflow_version': 1,
  'requester': _person,
  'problems': <Object>[],
  'started_at': '2026-12-30T06:48:50+00:00',
  'finished_at': null,
  'levels': [
    {
      'level_no': 1,
      'name': null,
      'completion': 'ALL',
      'min_approvals': null,
      'status': 'STOPPED',
      'tasks': [
        {
          'assignee': _person,
          'on_behalf_of': null,
          'status': 'RETURNED',
          'question': null,
          'answer': null,
          'remarks': 'Reduce to 90',
          'acted_at': '2026-12-30T06:48:50+00:00',
        },
      ],
    },
  ],
  'entries': [
    {
      'id': 1,
      'action': 'STARTED',
      'level_no': null,
      'actor': _person,
      'on_behalf_of': null,
      'remarks': null,
      'acted_at': '2026-12-30T06:48:50+00:00',
    },
  ],
};

Map<String, Object?> attachment({String type = 'application/pdf'}) => {
  'id': 'f1',
  'file_name': 'bill.pdf',
  'content_type': type,
  'size': 2048,
  'revision_no': 1,
  'uploaded_by': _person,
  'created_at': '2026-12-30T06:48:50+00:00',
};

/// Routes for one requisition with one task for the signed-in person.
void addDocuments(FakeServer server) => server.routes.addAll({
  'GET /api/documents/types': (_) => ok([
    {'code': 'REQUISITION', 'label': 'Material Requisition', 'module': 'x'},
  ]),
  'GET /api/documents': (_) =>
      page([document(), document(id: 'o1', type: 'PURCHASE_ORDER')]),
  'GET /api/requisitions': (_) => page([requisition()]),
  'GET /api/purchase-orders': (_) => page([order()]),
  'GET /api/requisitions/d1': (_) => ok(requisition()),
  'GET /api/purchase-orders/o1': (_) => ok(order()),
  'GET /api/approvals/inbox': (_) => page([task()]),
  'GET /api/approvals/tasks': (_) => page([task()]),
  'GET /api/approvals/history': (_) => ok([cycle()]),
  'GET /api/documents/d1/history': (_) => page([timelineEntry(1, 'Created')]),
  'GET /api/documents/d1/revisions': (_) => page([revision(2), revision(1)]),
  'GET /api/documents/d1/revisions/2': (_) => ok(revision(2, full: true)),
  'GET /api/documents/d1/attachments': (_) => ok([attachment()]),
  'GET /api/permissions/mine': (_) => ok(
    permissions(
      projects: {
        'p1': [
          'requisitions.view',
          'requisitions.create',
          'requisitions.approve',
          'purchase_orders.view',
        ],
      },
    ),
  ),
});
