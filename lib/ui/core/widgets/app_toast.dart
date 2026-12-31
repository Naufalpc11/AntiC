import 'package:flutter/material.dart';

/// Displays short-lived, auto-dismissing feedback banners.
///
/// Explicitly sets `persist: false` because Flutter's `SnackBar` defaults to
/// persisting indefinitely whenever an `action` (such as Undo) is attached.
class AppToast {
  const AppToast._();

  static void show(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration? duration,
  }) {
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
        duration:
            duration ??
            Duration(milliseconds: actionLabel != null ? 2000 : 1500),
        persist: false,
        action: (actionLabel != null && onAction != null)
            ? SnackBarAction(
                label: actionLabel,
                textColor: const Color(0xFF8AB4F8),
                onPressed: onAction,
              )
            : null,
      ),
    );
  }
}
