import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/authentication/me.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/network/paged.dart';

class CompanyRepository {
  const CompanyRepository(this._api);

  final ApiClient _api;

  Future<Paged<CompanyRef>> list({required int page, String search = ''}) =>
      _api.getPage(
        '/api/companies',
        CompanyRef.fromJson,
        page: page,
        query: {'q': search},
      );
}

final companyRepositoryProvider = Provider(
  (ref) => CompanyRepository(ref.watch(apiClientProvider)),
);
