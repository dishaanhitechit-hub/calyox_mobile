import 'package:flutter/material.dart';

import '../../../core/format/dates.dart';
import '../../../core/format/decimal.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/line_card.dart';
import '../../documents/data/document_wording.dart';
import '../data/requisition.dart';

/// The fields that only a requisition has.
List<Widget> requisitionDetails(Requisition requisition) => [
  DetailRow('Date', formatDay(requisition.date)),
  DetailRow('Required by', formatDay(requisition.requiredDate)),
  if (requisition.costCentre case final centre?)
    DetailRow('CC code', '${centre.code} (${centre.name})'),
  DetailRow('Priority', priorities[requisition.priority]),
  DetailRow('Remarks', requisition.remarks),
];

class RequisitionItems extends StatelessWidget {
  const RequisitionItems(this.requisition, {super.key});

  final Requisition requisition;

  @override
  Widget build(BuildContext context) {
    String money(String amount) =>
        formatAmount(amount, requisition.document.currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Items'),
        if (requisition.items.isEmpty)
          const Text('No items yet.')
        else ...[
          for (final item in requisition.items)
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
                    '${money(item.price)}, GST ${plainNumber(item.taxRate)}%',
                if (!isZero(item.ordered))
                  '${formatNumber(item.ordered)} ordered, '
                      '${formatNumber(item.balance)} left',
              ],
            ),
          Totals([
            ('Before GST', money(requisition.subtotal)),
            ('GST', money(requisition.tax)),
            ('Total', money(requisition.total)),
          ]),
        ],
      ],
    );
  }
}
