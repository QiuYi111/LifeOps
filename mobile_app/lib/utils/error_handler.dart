import 'package:flutter/material.dart';

enum ErrorType {
  network,
  authentication,
  calendar,
  sync,
  unknown,
}

class AppError {
  final String title;
  final String message;
  final ErrorType type;
  final Exception? exception;
  final StackTrace? stackTrace;

  AppError({
    required this.title,
    required this.message,
    required this.type,
    this.exception,
    this.stackTrace,
  });

  factory AppError.fromException(Exception exception, [StackTrace? stackTrace]) {
    if (exception.toString().contains('network') ||
        exception.toString().contains('connection')) {
      return AppError(
        title: 'Network Error',
        message: 'Please check your internet connection and try again.',
        type: ErrorType.network,
        exception: exception,
        stackTrace: stackTrace,
      );
    }

    if (exception.toString().contains('auth') ||
        exception.toString().contains('token')) {
      return AppError(
        title: 'Authentication Error',
        message: 'Your session has expired. Please reconnect your calendar.',
        type: ErrorType.authentication,
        exception: exception,
        stackTrace: stackTrace,
      );
    }

    return AppError(
      title: 'Something went wrong',
      message: exception.toString(),
      type: ErrorType.unknown,
      exception: exception,
      stackTrace: stackTrace,
    );
  }

  IconData get icon {
    switch (type) {
      case ErrorType.network:
        return Icons.wifi_off;
      case ErrorType.authentication:
        return Icons.lock_outline;
      case ErrorType.calendar:
        return Icons.calendar_today;
      case ErrorType.sync:
        return Icons.sync_problem;
      case ErrorType.unknown:
        return Icons.error_outline;
    }
  }

  Color get color {
    switch (type) {
      case ErrorType.network:
        return Colors.orange;
      case ErrorType.authentication:
        return Colors.red;
      case ErrorType.calendar:
        return Colors.blue;
      case ErrorType.sync:
        return Colors.purple;
      case ErrorType.unknown:
        return Colors.grey;
    }
  }
}

// Error handling utilities
class ErrorHandler {
  static void showErrorSnackBar(BuildContext context, AppError error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(error.icon, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(error.message)),
          ],
        ),
        backgroundColor: error.color,
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'DISMISS',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  static Future<void> showErrorDialog(
    BuildContext context,
    AppError error,
  ) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(error.icon, color: error.color, size: 48),
        title: Text(error.title),
        content: Text(error.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  static Future<void> showErrorWithAction(
    BuildContext context,
    AppError error, {
    String? actionLabel,
    VoidCallback? onAction,
  }) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(error.icon, color: error.color, size: 48),
        title: Text(error.title),
        content: Text(error.message),
        actions: [
          if (onAction != null)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                onAction();
              },
              child: Text(actionLabel ?? 'RETRY'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
        ],
      ),
    );
  }

  static void showSuccessSnackBar(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  static void showInfoSnackBar(
    BuildContext context,
    String message,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

// Exception handling wrapper
Future<T> handleError<T>({
  required Future<T> Function() tryBlock,
  required BuildContext context,
  String? errorMessage,
  VoidCallback? onError,
}) async {
  try {
    return await tryBlock();
  } catch (e, stackTrace) {
    if (e is Exception) {
      final error = AppError.fromException(e, stackTrace);
      ErrorHandler.showErrorSnackBar(context, error);
    } else {
      ErrorHandler.showErrorSnackBar(
        context,
        AppError(
          title: 'Error',
          message: errorMessage ?? e.toString(),
          type: ErrorType.unknown,
        ),
      );
    }
    onError?.call();
    rethrow;
  }
}

// Loading overlay utility
class LoadingOverlay {
  static OverlayEntry? _overlay;

  static void show(BuildContext context) {
    _overlay = OverlayEntry(
      builder: (context) => ColoredBox(
        color: Colors.black54,
        child: Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Loading...',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlay!);
  }

  static void hide() {
    _overlay?.remove();
    _overlay = null;
  }
}
