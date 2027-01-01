import '../../documents/data/document.dart';

class Requisition extends DocumentRecord {
  const Requisition(
    super.document, {
    required this.date,
    required this.requiredDate,
    required this.priority,
    required this.purpose,
    required this.remarks,
    required this.costCentre,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.items,
  });

  factory Requisition.fromJson(Map<String, dynamic> json) {
    final costCentre = json['cost_centre'] as Map<String, dynamic>?;
    return Requisition(
      Document.fromJson(json['document'] as Map<String, dynamic>),
      date: json['requisition_date'] as String,
      requiredDate: json['required_date'] as String?,
      priority: json['priority'] as String,
      purpose: json['purpose'] as String?,
      remarks: json['remarks'] as String?,
      costCentre: costCentre == null
          ? null
          : (
              id: costCentre['id'] as String,
              code: costCentre['code'] as String,
              name: costCentre['name'] as String,
            ),
      subtotal: json['subtotal'] as String,
      tax: json['tax_amount'] as String,
      total: json['total'] as String,
      items: [
        for (final item in json['items'] as List)
          RequisitionItem.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  final String date;
  final String? requiredDate;
  final String priority;
  final String? purpose;
  final String? remarks;
  final ({String id, String code, String name})? costCentre;
  final String subtotal;
  final String tax;
  final String total;
  final List<RequisitionItem> items;
}

/// Quantities and amounts are exact text. Only the server calculates them.
class RequisitionItem {
  const RequisitionItem({
    required this.id,
    required this.productId,
    required this.productCode,
    required this.productName,
    required this.description,
    required this.specification,
    required this.unitId,
    required this.unitCode,
    required this.quantity,
    required this.price,
    required this.taxRate,
    required this.ordered,
    required this.balance,
    required this.total,
  });

  factory RequisitionItem.fromJson(Map<String, dynamic> json) =>
      RequisitionItem(
        id: json['id'] as String,
        productId: json['product_id'] as String,
        productCode: json['product_code'] as String,
        productName: json['product_name'] as String,
        description: json['description'] as String?,
        specification: json['specification'] as String?,
        unitId: json['unit_id'] as String,
        unitCode: json['unit_code'] as String,
        quantity: json['quantity'] as String,
        price: json['est_unit_price'] as String,
        taxRate: json['tax_rate'] as String,
        ordered: json['ordered_quantity'] as String,
        balance: json['balance'] as String,
        total: json['total'] as String,
      );

  final String id;
  final String productId;
  final String productCode;
  final String productName;
  final String? description;
  final String? specification;
  final String unitId;
  final String unitCode;
  final String quantity;
  final String price;
  final String taxRate;
  final String ordered;

  /// What can still be ordered.
  final String balance;
  final String total;
}
