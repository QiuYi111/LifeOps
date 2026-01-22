import 'package:flutter_test/flutter_test.dart';
import 'package:lifeops/models/database.dart';
import 'package:lifeops/services/caldav_sync.dart';

void main() {
  group('CalDAVSync Service', () {
    late CalDAVSyncService syncService;

    setUp(() {
      syncService = CalDAVSyncService();
    });

    test('should build iCalendar format correctly', () {
      final task = Task(
        id: 1,
        title: 'Test Task',
        description: 'Test Description',
        startTime: DateTime(2025, 1, 22, 10, 0),
        endTime: DateTime(2025, 1, 22, 11, 0),
        priority: 'P1',
        status: 'pending',
        calendarId: '1',
        syncStatus: 'synced',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final ics = syncService.buildICalendar(task);

      expect(ics, contains('BEGIN:VCALENDAR'));
      expect(ics, contains('BEGIN:VEVENT'));
      expect(ics, contains('SUMMARY:Test Task'));
      expect(ics, contains('DESCRIPTION:Test Description'));
      expect(ics, contains('PRIORITY:3'));
      expect(ics, contains('END:VEVENT'));
      expect(ics, contains('END:VCALENDAR'));
    });

    test('should map P0 to priority 1', () {
      expect(syncService.mapPriorityToICalendar('P0'), 1);
    });

    test('should map P1 to priority 3', () {
      expect(syncService.mapPriorityToICalendar('P1'), 3);
    });

    test('should map P2 to priority 5', () {
      expect(syncService.mapPriorityToICalendar('P2'), 5);
    });

    test('should map P3 to priority 7', () {
      expect(syncService.mapPriorityToICalendar('P3'), 7);
    });

    test('should parse iCalendar VEVENT to task', () {
      const icsData = '''
BEGIN:VCALENDAR
VERSION:2.0
BEGIN:VEVENT
UID:test-id@example.com
DTSTART:20250122T100000Z
DTEND:20250122T110000Z
SUMMARY:Test Event
DESCRIPTION:Test Description
PRIORITY:3
STATUS:CONFIRMED
END:VEVENT
END:VCALENDAR
''';

      final task = syncService.parseICalendarToTask(icsData, '1');

      expect(task.title, 'Test Event');
      expect(task.description, 'Test Description');
      expect(task.priority, 'P1');
      expect(task.status, 'confirmed');
    });

    test('should handle sync conflict with P0 priority', () {
      final localTask = Task(
        id: 1,
        title: 'Local P0 Task',
        startTime: DateTime(2025, 1, 22, 10, 0),
        endTime: DateTime(2025, 1, 22, 11, 0),
        priority: 'P0',
        status: 'pending',
        calendarId: '1',
        syncStatus: 'synced',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final remoteTask = Task(
        id: 2,
        title: 'Remote Task',
        startTime: DateTime(2025, 1, 22, 10, 30),
        endTime: DateTime(2025, 1, 22, 11, 30),
        priority: 'P3',
        status: 'pending',
        calendarId: '1',
        syncStatus: 'synced',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final winner = syncService.resolveConflict(localTask, remoteTask);

      // P0 should always win
      expect(winner.id, localTask.id);
      expect(winner.priority, 'P0');
    });

    test('should handle sync conflict with P1 vs P3', () {
      final localTask = Task(
        id: 1,
        title: 'Local P1 Task',
        startTime: DateTime(2025, 1, 22, 10, 0),
        endTime: DateTime(2025, 1, 22, 11, 0),
        priority: 'P1',
        status: 'pending',
        calendarId: '1',
        syncStatus: 'synced',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final remoteTask = Task(
        id: 2,
        title: 'Remote P3 Task',
        startTime: DateTime(2025, 1, 22, 10, 30),
        endTime: DateTime(2025, 1, 22, 11, 30),
        priority: 'P3',
        status: 'pending',
        calendarId: '1',
        syncStatus: 'synced',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final winner = syncService.resolveConflict(localTask, remoteTask);

      // P1 should win over P3
      expect(winner.id, localTask.id);
      expect(winner.priority, 'P1');
    });
  });
}
