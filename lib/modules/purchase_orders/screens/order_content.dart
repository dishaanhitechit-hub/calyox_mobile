import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/format/dates.dart';
import '../../../core/format/decimal.dart';
import '../../../core/routing/guard.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/line_card.dart';
import '../../../core/widgets/state_views.dart';
import '../../documents/data/document.dart';
import '../data/gst_states.dart';
import '../data/purchase_order.dart';

/// The fields that only a purchase order has.
List<Widget> orderDetails(PurchaseOrder order) => [
  DetailRow('Supplier', '${order.supplierName} (${order.supplierCode})'),
  DetailRow("Supplier's GSTIN", order.supplierGstin),
  DetailRow("Supplier's state", stateName(order.supplierState)),
  DetailRow('Place of supply', stateName(order.placeOfSupply)),
  DetailRow('Order date', formatDay(order.date)),
  DetailRow('Expected delivery', formatDay(order.expectedDelivery)),
  DetailRow('Payment terms', order.paymentTerms),
  DetailRow('Delivery terms', order.deliveryTerms),
  DetailRow('Delivery address', order.deliveryAddress),
  if (order.issuedAt case final at?)
    DetailRow(
      'Issued',
      '${formatDateTime(at)}, revision ${order.issuedRevision}',
    ),
  DetailRow('Remarks', order.remarks),
];

class OrderItems extends StatelessWidget {
  const OrderItems(this.order, this.companyId, {super.key});

  final PurchaseOrder order;
  final String companyId;

  @override
  Widget build(BuildContext context) {
    String money(String amount) =>
        formatAmount(amount, order.document.currency);
    final betweenStates = !isZero(order.igst) && isZero(order.cgst);
    final supplierHasOlder =
        order.issuedRevision != null &&
        order.issuedRevision != order.document.revision &&
        order.document.status != 'CANCELLED';
    final requisitions = {
      for (final item in order.items)
        item.requisitionId: item.requisitionNumber,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (supplierHasOlder) ...[
          const SizedBox(height: 16),
          NoticeBox(
            'The supplier still has revision ${order.issuedRevision}. You can '
            'read it under Revisions.',
          ),
        ],
        const SectionTitle('Items'),
        for (final item in order.items)
          LineCard(
            title: item.productName,
            amount: money(item.total),
            lines: [
              [
                item.productCode,
                ?item.description,
                ?item.specification,
              ].join(' · '),
              '${formatNumber(item.quantity)} ${item.unitCode} at '
                  '${money(item.price)}, GST ${plainNumber(item.gstRate)}%',
              if (!isZero(item.discount)) 'Less ${money(item.discount)}',
              if (item.issuedQuantity case final issued?
                  when issued != item.quantity)
                'Supplier has ${formatNumber(issued)}',
            ],
          ),
        Totals([
          ('Before GST', money(order.taxable)),
          if (betweenStates)
            ('IGST', money(order.igst))
          else ...[
            ('CGST', money(order.cgst)),
            ('SGST', money(order.sgst)),
          ],
          ('Total', money(order.total)),
        ]),
        const SectionTitle('Made from'),
        for (final MapEntry(key: id, value: number) in requisitions.entries)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(number),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push(
                Routes.document((
                  companyId: companyId,
                  type: DocumentTypes.requisition,
                  id: id,
                )),
              ),
            ),
          ),
      ],
    );
  }
}
