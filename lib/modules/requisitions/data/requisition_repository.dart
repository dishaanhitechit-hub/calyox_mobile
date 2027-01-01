import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged.dart';
import '../../../core/widgets/choice_fields.dart';
import '../../documents/data/document.dart';
import 'requisition.dart';

/// What choosing a product also fills in.
typedef ProductDefaults = ({String unitId, String unitCode, String taxRate});

class RequisitionRepository {
  const RequisitionRepository(this._api);

  final ApiClient _api;

  /// A random text. One per form, and the same one when sending again.
  static String newKey() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }

  Future<Requisition> get(DocumentRef document) => _api.get(
    '/api/requisitions/${document.id}',
    Requisition.fromJson,
    companyId: document.companyId,
  );

  /// Creates one draft for each [key], however often it is sent.
  Future<Requisition> create(String companyId, String key, Json body) async {
    try {
      return Requisition.fromJson(
        await _api.post(
          '/api/requisitions',
          body: body,
          companyId: companyId,
          onceKey: key,
        ),
      );
    } on ApiException catch (error) {
      if (error.code != 'IDEMPOTENCY_KEY_REUSED') rethrow;
      // An earlier try was saved, its answer got lost, and the form was
      // changed since.
      throw ApiException(
        error.kind,
        'An earlier try was already saved, before your last changes. Open it '
        'from the list and make the changes there.',
        code: error.code,
      );
    }
  }

  /// [body] has the row_version that was loaded.
  Future<void> update(DocumentRef document, Json body) => _api.put(
    '/api/requisitions/${document.id}',
    body: body,
    companyId: document.companyId,
  );

  Future<Paged<Choice>> departments(String companyId, String search) =>
      _choices('/api/departments', companyId, {'q': search}, (json) => null);

  /// The ones that a project can use, also those of the whole company.
  Future<Paged<Choice>> costCentres(
    String companyId,
    String projectId,
    String search,
  ) => _choices('/api/cost-centres', companyId, {
    'q': search,
    'project_id': projectId,
    'include_company_wide': true,
  }, _code);

  Future<Paged<Choice>> units(String companyId, String search) => _api.getPage(
    '/api/products/units',
    (json) => Choice(
      json['id'] as String,
      json['code'] as String,
      hint: json['name'] as String,
    ),
    query: {'q': search, 'is_active': true},
    companyId: companyId,
  );

  /// The data of each choice is [ProductDefaults].
  Future<Paged<Choice>> products(String companyId, String search) => _choices(
    '/api/products',
    companyId,
    {'q': search},
    _code,
    data: (json) => (
      unitId: json['unit_id'] as String,
      unitCode: json['unit_code'] as String,
      taxRate: json['gst_rate'] as String,
    ),
  );

  static String _code(Json json) => json['code'] as String;

  Future<Paged<Choice>> _choices(
    String path,
    String companyId,
    Json query,
    String? Function(Json json) hint, {
    Object? Function(Json json)? data,
  }) => _api.getPage(
    path,
    (json) => Choice(
      json['id'] as String,
      json['name'] as String,
      hint: hint(json),
      data: data?.call(json),
    ),
    query: {...query, 'is_active': true},
    companyId: companyId,
  );
}

final requisitionRepositoryProvider = Provider(
  (ref) => RequisitionRepository(ref.watch(apiClientProvider)),
);
