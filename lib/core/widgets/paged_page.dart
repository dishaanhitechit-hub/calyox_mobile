import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/paged_notifier.dart';
import 'async_page.dart';
import 'state_views.dart';

/// A list that loads the next page when the person nears the end.
class PagedPage<T> extends StatelessWidget {
  const PagedPage({
    required this.value,
    required this.onRefresh,
    required this.onLoadMore,
    required this.itemBuilder,
    required this.empty,
    this.hasFloatingButton = false,
    super.key,
  });

  final AsyncValue<PagedList<T>> value;
  final Future<void> Function() onRefresh;
  final VoidCallback onLoadMore;
  final Widget Function(T item) itemBuilder;
  final Widget empty;
  final bool hasFloatingButton;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollMetricsNotification>(
        // Also covers a first page that is too short to scroll.
        onNotification: (notification) => _check(notification.metrics),
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (notification) => _check(notification.metrics),
          child: AsyncPage(
            value: value,
            onRefresh: onRefresh,
            hasFloatingButton: hasFloatingButton,
            slivers: (list) {
              final items = list.pages.items;
              if (items.isEmpty) {
                return [
                  SliverFillRemaining(hasScrollBody: false, child: empty),
                ];
              }
              return [
                SliverList.separated(
                  itemCount: items.length,
                  itemBuilder: (_, index) => itemBuilder(items[index]),
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                ),
                SliverToBoxAdapter(child: _footer(list)),
              ];
            },
          ),
        ),
      );

  bool _check(ScrollMetrics metrics) {
    if (metrics.axis == Axis.vertical &&
        metrics.extentAfter < 400 &&
        value.value?.moreError == null) {
      onLoadMore();
    }
    return false;
  }

  Widget _footer(PagedList<T> list) {
    if (list.moreError case final error?) {
      return MessageView.error(error, onRetry: onLoadMore);
    }
    if (!list.loadingMore) return const SizedBox.shrink();
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Center(
        child: CircularProgressIndicator(semanticsLabel: 'Loading more'),
      ),
    );
  }
}
