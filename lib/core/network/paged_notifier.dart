import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_exception.dart';
import 'paged.dart';

/// The pages loaded so far, and what is happening with the next one.
class PagedList<T> {
  const PagedList(this.pages, {this.loadingMore = false, this.moreError});

  final Paged<T> pages;
  final bool loadingMore;
  final ApiException? moreError;
}

/// Loads a list page by page. Used by every searchable list.
abstract class PagedNotifier<T> extends AsyncNotifier<PagedList<T>> {
  int _run = 0;

  Future<Paged<T>> fetch(int page);
  String idOf(T item);

  /// Subclasses call this from `build`, after watching what they depend on.
  Future<PagedList<T>> loadFirst() async {
    _run++;
    return PagedList(await fetch(1));
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        state.isLoading ||
        current.loadingMore ||
        !current.pages.hasMore) {
      return;
    }
    final run = _run;
    final loaded = current.pages;
    state = AsyncData(PagedList(loaded, loadingMore: true));
    PagedList<T> result;
    try {
      final next = await fetch(loaded.page + 1);
      // A record added meanwhile moves the others along, so skip repeats.
      final known = loaded.items.map(idOf).toSet();
      result = PagedList(
        Paged(
          items: [
            ...loaded.items,
            ...next.items.where((item) => !known.contains(idOf(item))),
          ],
          page: next.page,
          pageSize: next.pageSize,
          total: next.total,
        ),
      );
    } on ApiException catch (error) {
      result = PagedList(loaded, moreError: error);
    }
    if (ref.mounted && run == _run) state = AsyncData(result);
  }
}
