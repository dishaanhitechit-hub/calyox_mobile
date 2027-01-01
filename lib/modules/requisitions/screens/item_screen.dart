import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/decimal.dart';
import '../../../core/widgets/choice_fields.dart';
import '../../../core/widgets/form_widgets.dart';
import '../data/requisition_draft.dart';
import '../data/requisition_repository.dart';

/// One line of a requisition. Gives an [ItemDraft] back; nothing is saved yet.
class ItemScreen extends ConsumerStatefulWidget {
  const ItemScreen({
    required this.companyId,
    required this.item,
    required this.errors,
    super.key,
  });

  final String companyId;

  /// Null for a new line.
  final ItemDraft? item;

  /// What the server said about this line when it was last sent.
  final Map<String, String> errors;

  @override
  ConsumerState<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends ConsumerState<ItemScreen> with FormSubmit {
  late final _quantity = TextEditingController(text: widget.item?.quantity);
  late final _price = TextEditingController(text: widget.item?.price);
  late final _taxRate = TextEditingController(text: widget.item?.taxRate);
  late final _description = TextEditingController(
    text: widget.item?.description,
  );
  late final _specification = TextEditingController(
    text: widget.item?.specification,
  );
  Choice? _product;
  Choice? _unit;

  @override
  Set<String> get fieldNames => const {};

  @override
  void initState() {
    super.initState();
    if (widget.item case final item?) {
      _product = Choice(item.productId, item.productName);
      if (item.unitId case final id?) _unit = Choice(id, item.unitCode);
    }
    showFieldErrors(widget.errors);
  }

  @override
  void dispose() {
    for (final text in [
      _quantity,
      _price,
      _taxRate,
      _description,
      _specification,
    ]) {
      text.dispose();
    }
    super.dispose();
  }

  void _chooseProduct(Choice? product) => setState(() {
    _product = product;
    // The usual unit and GST rate of this product. Both can be changed.
    if (product?.data case final ProductDefaults usual) {
      _unit = Choice(usual.unitId, usual.unitCode);
      _taxRate.text = plainNumber(usual.taxRate);
    }
  });

  Future<void> _done() async {
    final valid = await submit(() async {});
    if (!valid || !mounted) return;
    Navigator.pop(
      context,
      ItemDraft(
        id: widget.item?.id,
        productId: _product!.id,
        productName: _product!.label,
        unitId: _unit?.id,
        unitCode: _unit?.label ?? '',
        quantity: _quantity.text.trim(),
        price: _price.text.trim(),
        taxRate: _taxRate.text.trim(),
        description: _description.text.trim(),
        specification: _specification.text.trim(),
      ),
    );
  }

  void _refresh(String _) => setState(() {});

  @override
  Widget build(BuildContext context) {
    final repository = ref.read(requisitionRepositoryProvider);
    final estimate = estimateLine(
      quantity: _quantity.text,
      price: _price.text,
      rate: _taxRate.text,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item == null ? 'Add item' : 'Change item'),
      ),
      body: FormPage(
        formKey: formKey,
        children: [
          ChoiceField(
            label: 'Product',
            value: _product,
            load: (search) => repository.products(widget.companyId, search),
            validator: validator('product_id', filled),
            onChanged: _chooseProduct,
          ),
          const SizedBox(height: 16),
          PlainField(
            controller: _quantity,
            label: 'Quantity',
            decimal: true,
            onChanged: _refresh,
            validator: validator(
              'quantity',
              (value) => checkDecimal(value, places: 3),
            ),
          ),
          const SizedBox(height: 16),
          ChoiceField(
            label: 'Unit',
            value: _unit,
            load: (search) => repository.units(widget.companyId, search),
            validator: validator('unit_id'),
            onChanged: (unit) => setState(() => _unit = unit),
          ),
          const SizedBox(height: 16),
          PlainField(
            controller: _price,
            label: 'Price per unit',
            decimal: true,
            onChanged: _refresh,
            validator: validator(
              'est_unit_price',
              (value) => checkDecimal(value, places: 2),
            ),
          ),
          const SizedBox(height: 16),
          PlainField(
            controller: _taxRate,
            label: 'GST %',
            decimal: true,
            onChanged: _refresh,
            validator: validator(
              'tax_rate',
              (value) => checkDecimal(value, places: 2, needed: false),
            ),
          ),
          const SizedBox(height: 16),
          PlainField(
            controller: _description,
            label: 'Description (optional)',
            maxLength: 500,
            validator: validator('description'),
          ),
          const SizedBox(height: 16),
          PlainField(
            controller: _specification,
            label: 'Specification (optional)',
            lines: 2,
            maxLength: 4000,
            validator: validator('specification'),
          ),
          const SizedBox(height: 16),
          Text(
            'Estimate with GST: '
            '${estimate == null ? '—' : formatNumber(estimate.total)}',
          ),
          const SizedBox(height: 24),
          SubmitButton(
            label: widget.item == null ? 'Add item' : 'Done',
            busy: busy,
            onPressed: _done,
          ),
        ],
      ),
    );
  }
}
