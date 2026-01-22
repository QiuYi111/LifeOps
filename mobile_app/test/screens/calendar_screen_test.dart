import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeops/screens/calendar/calendar_screen.dart';
import 'package:table_calendar/table_calendar.dart';

void main() {
  group('CalendarScreen Widget Tests', () {
    testWidgets('should display calendar widget', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: CalendarScreen(),
          ),
        ),
      );

      expect(find.byType(TableCalendar), findsOneWidget);
    });

    testWidgets('should have view toggle buttons', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: CalendarScreen(),
          ),
        ),
      );

      expect(find.text('Month'), findsOneWidget);
      expect(find.text('Week'), findsOneWidget);
      expect(find.text('Day'), findsOneWidget);
    });

    testWidgets('should display selected date label', (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: CalendarScreen(),
          ),
        ),
      );

      expect(find.textContaining('Tasks for'), findsOneWidget);
    });
  });
}
