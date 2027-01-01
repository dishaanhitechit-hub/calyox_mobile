import '../../documents/data/document.dart';

class PurchaseOrder extends DocumentRecord {
  const PurchaseOrder(
    super.document, {
    required this.supplierName,
    required this.supplierCode,
    required this.supplierGstin,
    required this.supplierState,
    required this.placeOfSupply,
    required this.date,
    required this.expectedDelivery,
    required this.paymentTerms,
    required this.deliveryTerms,
    required this.deliveryAddress,
    required this.remarks,
    required this.issuedAt,
    required this.issuedRevision,
    required this.taxable,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.total,
    required this.items,
  });

  factory PurchaseOrder.fromJson(Map<String, dynamic> json) {
    final supplier = json['supplier'] as Map<String, dynamic>;
    final issuedAt = json['issued_at'] as String?;
    return PurchaseOrder(
      Document.fromJson(json['document'] as Map<String, dynamic>),
      supplierName: supplier['name'] as String,
      supplierCode: supplier['code'] as String,
      supplierGstin: supplier['gstin'] as String?,
      supplierState: json['supplier_state'] as String,
      placeOfSupply: json['place_of_supply'] as String,
      date: json['order_date'] as String,
      expectedDelivery: json['expected_delivery'] as String?,
      paymentTerms: json['payment_terms'] as String?,
      deliveryTerms: json['delivery_terms'] as String?,
      deliveryAddress: json['delivery_address'] as String?,
      remarks: json['remarks'] as String?,
      issuedAt: issuedAt == null ? null : DateTime.parse(issuedAt),
      issuedRevision: json['issued_revision_no'] as int?,
      taxable: json['taxable'] as String,
      cgst: json['cgst'] as String,
      sgst: json['sgst'] as String,
      igst: json['igst'] as String,
      total: json['total'] as String,
      items: [
        for (final item in json['items'] as List)
          OrderItem.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  final String supplierName;
  final String supplierCode;
  final String? supplierGstin;
  final String supplierState;
  final String placeOfSupply;
  final String date;
  final String? expectedDelivery;
  final String? paymentTerms;
  final String? deliveryTerms;
  final String? deliveryAddress;
  final String? remarks;
  final DateTime? issuedAt;

  /// The version the supplier has. Null: never issued.
  final int? issuedRevision;
  final String taxable;
  final String cgst;
  final String sgst;
  final String igst;
  final String total;
  final List<OrderItem> items;
}

class OrderItem {
  const OrderItem({
    required this.productCode,
    required this.productName,
    required this.description,
    required this.specification,
    required this.unitCode,
    required this.quantity,
    required this.issuedQuantity,
    required this.price,
    required this.discount,
    required this.gstRate,
    required this.total,
    required this.requisitionId,
    required this.requisitionNumber,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
    productCode: json['product_code'] as String,
    productName: json['product_name'] as String,
    description: json['description'] as String?,
    specification: json['specification'] as String?,
    unitCode: json['unit_code'] as String,
    quantity: json['quantity'] as String,
    issuedQuantity: json['issued_quantity'] as String?,
    price: json['unit_price'] as String,
    discount: json['discount'] as String,
    gstRate: json['gst_rate'] as String,
    total: json['total'] as String,
    requisitionId: json['requisition_id'] as String,
    requisitionNumber: json['requisition_number'] as String,
  );

  final String productCode;
  final String productName;
  final String? description;
  final String? specification;
  final String unitCode;
  final String quantity;
  final String? issuedQuantity;
  final String price;
  final String discount;
  final String gstRate;
  final String total;
  final String requisitionId;
  final String requisitionNumber;
}
