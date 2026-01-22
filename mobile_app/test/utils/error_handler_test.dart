import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeops/utils/error_handler.dart';

void main() {
  group('AppError', () {
    test('should create network error', () {
      final error = AppError(
        title: 'Network Error',
        message: 'Connection failed',
        type: ErrorType.network,
      );

      expect(error.title, 'Network Error');
      expect(error.message, 'Connection failed');
      expect(error.type, ErrorType.network);
      expect(error.icon, Icons.wifi_off);
      expect(error.color, Colors.orange);
    });

    test('should create authentication error', () {
      final error = AppError(
        title: 'Auth Error',
        message: 'Invalid credentials',
        type: ErrorType.authentication,
      );

      expect(error.icon, Icons.lock_outline);
      expect(error.color, Colors.red);
    });

    test('should create calendar error', () {
      final error = AppError(
        title: 'Calendar Error',
        message: 'Calendar not found',
        type: ErrorType.calendar,
      );

      expect(error.icon, Icons.calendar_today);
      expect(error.color, Colors.blue);
    });

    test('should create sync error', () {
      final error = AppError(
        title: 'Sync Error',
        message: 'Sync failed',
        type: ErrorType.sync,
      );

      expect(error.icon, Icons.sync_problem);
      expect(error.color, Colors.purple);
    });

    test('should create unknown error', () {
      final error = AppError(
        title: 'Unknown Error',
        message: 'Something went wrong',
        type: ErrorType.unknown,
      );

      expect(error.icon, Icons.error_outline);
      expect(error.color, Colors.grey);
    });

    test('should parse network exception', () {
      final exception = Exception('Network connection failed');
      final error = AppError.fromException(exception);

      expect(error.type, ErrorType.network);
      expect(error.title, 'Network Error');
    });

    test('should parse authentication exception', () {
      final exception = Exception('Authentication token expired');
      final error = AppError.fromException(exception);

      expect(error.type, ErrorType.authentication);
      expect(error.title, 'Authentication Error');
    });

    test('should parse unknown exception', () {
      final exception = Exception('Random error');
      final error = AppError.fromException(exception);

      expect(error.type, ErrorType.unknown);
      expect(error.title, 'Something went wrong');
    });
  });

  group('LoadingOverlay', () {
    testWidgets('should show loading overlay', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(),
          ),
        ),
      );

      final context = tester.element(find.byType(Scaffold));
      LoadingOverlay.show(context);
      await tester.pump();

      expect(find.byType(ColoredBox), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      LoadingOverlay.hide();
      await tester.pump();

      expect(find.byType(ColoredBox), findsNothing);
    });
  });
}
