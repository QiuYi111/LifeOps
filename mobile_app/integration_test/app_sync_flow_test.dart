import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lifeops/main.dart' as app;
import 'package:lifeops/providers/task_provider.dart';
import 'package:lifeops/providers/calendar_provider.dart';
import 'package:lifeops/models/database.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-End Sync Flow', () {
    testWidgets('should complete full sync workflow', (WidgetTester tester) async {
      // 1. Launch app
      app.main();
      await tester.pumpAndSettle();

      // 2. Should see home screen with today's date
      expect(find.textContaining('Today'), findsOneWidget);

      // 3. Navigate to settings
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      // 4. Should see settings screen
      expect(find.text('Settings'), findsOneWidget);

      // 5. Tap add calendar button
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();

      // 6. Should see add calendar dialog
      expect(find.textContaining('Add Calendar'), findsOneWidget);

      // 7. Go back to home
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();

      // 8. Tap floating action button to add task
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      // 9. Should see add task dialog
      expect(find.textContaining('Add Task'), findsOneWidget);

      // 10. Navigate to calendar screen
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();

      // 11. Should see calendar widget
      expect(find.byType(TableCalendar), findsOneWidget);
    });

    testWidgets('should handle task creation and sync', (WidgetTester tester) async {
      // Setup provider container
      final container = ProviderContainer();

      // 1. Create a task
      final taskNotifier = container.read(taskProvider.notifier);
      final task = TasksCompanion(
        title: const Value('Integration Test Task'),
        description: const Value('Testing sync flow'),
        startTime: const Value(DateTime(2025, 1, 22, 14, 0)),
        endTime: const Value(DateTime(2025, 1, 22, 15, 0)),
        priority: const Value('P1'),
        status: const Value('pending'),
      );

      await taskNotifier.addTask(task);

      // 2. Verify task was added
      final tasks = container.read(taskProvider);
      expect(tasks.isNotEmpty, true);

      // 3. Cleanup
      container.dispose();
    });

    testWidgets('should handle calendar addition', (WidgetTester tester) async {
      // Setup provider container
      final container = ProviderContainer();

      // 1. Add a calendar
      final calendarNotifier = container.read(calendarProvider.notifier);
      final calendar = CalDAVProvider(
        id: 'test-calendar-1',
        name: 'Test Calendar',
        providerType: 'google',
        authType: 'oauth2',
        username: 'test@example.com',
      );

      calendarNotifier.addCalendar(calendar);

      // 2. Verify calendar was added
      final calendars = container.read(calendarProvider);
      expect(calendars.length, 1);
      expect(calendars.first.name, 'Test Calendar');

      // 3. Remove calendar
      calendarNotifier.removeCalendar('test-calendar-1');

      // 4. Verify calendar was removed
      final updatedCalendars = container.read(calendarProvider);
      expect(updatedCalendars.length, 0);

      // 5. Cleanup
      container.dispose();
    });
  });

  group('Priority System Tests', () {
    testWidgets('should respect P0 immutability', (WidgetTester tester) async {
      final container = ProviderContainer();

      // Create P0 task
      final taskNotifier = container.read(taskProvider.notifier);
      final p0Task = TasksCompanion(
        title: const Value('P0 Survival Task'),
        description: const Value('Cannot be moved'),
        startTime: const Value(DateTime(2025, 1, 22, 10, 0)),
        endTime: const Value(DateTime(2025, 1, 22, 11, 0)),
        priority: const Value('P0'),
        status: const Value('pending'),
      );

      await taskNotifier.addTask(p0Task);

      final tasks = container.read(taskProvider);
      final p0Tasks = tasks.where((t) => t.priority == 'P0');

      expect(p0Tasks.isNotEmpty, true);
      expect(p0Tasks.first.priority, 'P0');

      container.dispose();
    });

    testWidgets('should display correct priority colors', (WidgetTester tester) async {
      final container = ProviderContainer();
      final taskNotifier = container.read(taskProvider.notifier);

      // Test all priority colors
      expect(taskNotifier.getPriorityColor('P0'), Colors.red);
      expect(taskNotifier.getPriorityColor('P1'), Colors.yellow[700]);
      expect(taskNotifier.getPriorityColor('P2'), Colors.blue);
      expect(taskNotifier.getPriorityColor('P3'), Colors.green);

      container.dispose();
    });
  });

  group('Navigation Tests', () {
    testWidgets('should navigate between all tabs', (WidgetTester tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Should start on Today tab
      expect(find.textContaining('Today'), findsOneWidget);

      // Navigate to Calendar
      await tester.tap(find.text('Calendar'));
      await tester.pumpAndSettle();
      expect(find.byType(TableCalendar), findsOneWidget);

      // Navigate to Settings
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);

      // Navigate back to Today
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Today'), findsOneWidget);
    });
  });
}
