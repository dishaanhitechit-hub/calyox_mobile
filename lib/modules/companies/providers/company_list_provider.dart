import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/authentication/me.dart';
import '../../../core/network/paged.dart';
import '../../../core/network/paged_notifier.dart';
import '../data/company_repository.dart';

/// Every company, for a Super Admin. The argument is the search text.
final companyListProvider = AsyncNotifierProvider.autoDispose
    .family<CompanyListNotifier, PagedList<CompanyRef>, String>(
      CompanyListNotifier.new,
    );

class CompanyListNotifier extends PagedNotifier<CompanyRef> {
  CompanyListNotifier(this.search);

  final String search;

  @override
  Future<PagedList<CompanyRef>> build() => loadFirst();

  @override
  Future<Paged<CompanyRef>> fetch(int page) =>
      ref.read(companyRepositoryProvider).list(page: page, search: search);

  @override
  String idOf(CompanyRef item) => item.id;
}
