import '../../../core/format/decimal.dart';
import 'requisition.dart';

/// One line while it is being written. Numbers stay as they were typed.
class ItemDraft {
  const ItemDraft({
    required this.productId,
    required this.productName,
    required this.unitId,
    required this.unitCode,
    required this.quantity,
    required this.price,
    required this.taxRate,
    required this.description,
    required this.specification,
    this.id,
  });

  factory ItemDraft.of(RequisitionItem item) => ItemDraft(
    id: item.id,
    productId: item.productId,
    productName: item.productName,
    unitId: item.unitId,
    unitCode: item.unitCode,
    quantity: plainNumber(item.quantity),
    price: plainNumber(item.price),
    taxRate: plainNumber(item.taxRate),
    description: item.description ?? '',
    specification: item.specification ?? '',
  );

  /// The ID of a line that was saved before, so that the server can say what
  /// changed.
  final String? id;
  final String productId;
  final String productName;

  /// Null: the server uses the unit of the product.
  final String? unitId;
  final String unitCode;
  final String quantity;
  final String price;

  /// Empty: the server uses the GST rate of the product.
  final String taxRate;
  final String description;
  final String specification;

  /// Only a preview. The server calculates what counts.
  Estimate? get estimate =>
      estimateLine(quantity: quantity, price: price, rate: taxRate);

  Map<String, dynamic> toJson() => {
    'id': id,
    'product_id': productId,
    'unit_id': unitId,
    'quantity': withoutCommas(quantity),
    'est_unit_price': withoutCommas(price),
    'tax_rate': textOrNull(withoutCommas(taxRate)),
    'description': textOrNull(description),
    'specification': textOrNull(specification),
  };
}

/// The server stores nothing instead of an empty text.
String? textOrNull(String text) => text.trim().isEmpty ? null : text.trim();
