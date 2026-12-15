import "package:flutter/material.dart";
import "package:hooks_riverpod/hooks_riverpod.dart";
import "package:lucide_icons_flutter/lucide_icons.dart";

import "../../l10n/l10n.dart";
import "../network/api_failure.dart";
import "empty_state_view.dart";
import "error_state_view.dart";
import "skeletons.dart";

class AsyncStateView<T> extends StatelessWidget {
  const AsyncStateView({
    required this.value,
    required this.dataBuilder,
    required this.onRetry,
    super.key,
    this.skeleton,
    this.isEmpty,
    this.emptyView,
    this.emptyMessage,
    this.emptyIcon = LucideIcons.inbox,
    this.errorMessageBuilder,
    this.retryLabel,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) dataBuilder;
  final VoidCallback onRetry;
  final Widget? skeleton;
  final bool Function(T data)? isEmpty;
  final Widget? emptyView;
  final String? emptyMessage;
  final IconData emptyIcon;
  final String Function(Object error, StackTrace? stackTrace)? errorMessageBuilder;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => skeleton ?? const ListTileSkeleton(),
      error: (error, stackTrace) {
        final message = errorMessageBuilder != null
            ? errorMessageBuilder!(error, stackTrace)
            : error is ApiFailure
            ? error.localizedMessage(context.l10n)
            : context.l10n.errorUnexpected;
        return ErrorStateView(message: message, onRetry: onRetry, retryLabel: retryLabel);
      },
      data: (data) {
        if (isEmpty != null && isEmpty!(data)) {
          return emptyView ?? EmptyStateView(icon: emptyIcon, message: emptyMessage ?? context.l10n.emptyNoData);
        }
        return dataBuilder(data);
      },
    );
  }
}
