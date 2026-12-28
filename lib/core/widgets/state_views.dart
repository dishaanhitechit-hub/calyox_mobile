import 'package:flutter/material.dart';

import '../network/api_exception.dart';

/// An icon, a message and at most one action: for empty and error states.
class MessageView extends StatelessWidget {
  const MessageView({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  factory MessageView.error(ApiException error, {VoidCallback? onRetry}) {
    final reference = error.correlationId;
    final needsSupport =
        reference != null &&
        (error.kind == ApiErrorKind.server ||
            error.kind == ApiErrorKind.unexpected);
    final (icon, title) = switch (error.kind) {
      ApiErrorKind.noConnection ||
      ApiErrorKind.timeout => (Icons.cloud_off_outlined, 'No connection'),
      ApiErrorKind.forbidden => (Icons.lock_outline, 'No access'),
      ApiErrorKind.notFound => (Icons.search_off, 'Not found'),
      _ => (Icons.error_outline, 'This could not be loaded'),
    };
    return MessageView(
      icon: icon,
      title: title,
      message: needsSupport
          ? '${error.message}\nReference: $reference'
          : error.message,
      actionLabel: onRetry == null ? null : 'Try again',
      onAction: onRetry,
    );
  }

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message case final message?) ...[
              const SizedBox(height: 8),
              Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel case final label?) ...[
              const SizedBox(height: 20),
              OutlinedButton(onPressed: onAction, child: Text(label)),
            ],
          ],
        ),
      ),
    );
  }
}

/// A coloured line of text for form errors and notices.
class NoticeBox extends StatelessWidget {
  const NoticeBox(this.message, {this.isError = false, super.key});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = isError
        ? colors.onErrorContainer
        : colors.onSecondaryContainer;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isError ? colors.errorContainer : colors.secondaryContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.info_outline,
              size: 20,
              color: foreground,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: TextStyle(color: foreground)),
            ),
          ],
        ),
      ),
    );
  }
}
