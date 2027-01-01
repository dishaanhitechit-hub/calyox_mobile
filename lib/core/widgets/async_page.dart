import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_exception.dart';
import 'state_views.dart';

/// The body of a screen that loads data: loading, error and pull to refresh.
///
/// If a refresh fails because there is no connection, the last data stays
/// visible with a notice. After any other error it is hidden, because the
/// person may have lost access to it.
class AsyncPage<T> extends StatelessWidget {
  const AsyncPage({
    required this.value,
    required this.onRefresh,
    required this.slivers,
    this.controller,
    this.hasFloatingButton = false,
    super.key,
  });

  final AsyncValue<T> value;
  final Future<void> Function() onRefresh;
  final List<Widget> Function(T data) slivers;
  final ScrollController? controller;

  /// Leaves room at the end, so that the button never covers the last item.
  final bool hasFloatingButton;

  /// Errors are shown by the page itself, so the spinner only has to stop.
  Future<void> _refresh() async {
    try {
      await onRefresh();
    } on Object {
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = value.hasError ? ApiException.from(value.error!) : null;
    final showData = value.hasValue && (error == null || error.isOffline);
    final List<Widget> content;
    if (showData) {
      content = [
        if (error != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: NoticeBox('Not up to date. ${error.message}'),
            ),
          ),
        ...slivers(value.value as T),
      ];
    } else if (error != null && !value.isLoading) {
      content = [
        SliverFillRemaining(
          hasScrollBody: false,
          child: MessageView.error(error, onRetry: _refresh),
        ),
      ];
    } else {
      content = const [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(semanticsLabel: 'Loading'),
          ),
        ),
      ];
    }
    return RefreshIndicator(
      onRefresh: _refresh,
      child: LayoutBuilder(
        builder: (context, constraints) => CustomScrollView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            for (final sliver in content)
              SliverPadding(
                // Keeps lines readable on tablets.
                padding: EdgeInsets.symmetric(
                  horizontal: max(16, (constraints.maxWidth - 640) / 2),
                ),
                sliver: sliver,
              ),
            SliverSafeArea(
              top: false,
              sliver: SliverToBoxAdapter(
                child: SizedBox(height: hasFloatingButton ? 96 : 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
