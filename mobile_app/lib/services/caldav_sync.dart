import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/database.dart';

class CalDAVSyncService {
  final String baseUrl;
  final String? username;
  final String? password;
  final String? accessToken;

  CalDAVSyncService({
    required this.baseUrl,
    this.username,
    this.password,
    this.accessToken,
  });

  // Basic Auth headers
  Map<String, String> get _authHeaders {
    if (accessToken != null) {
      return {
        'Authorization': 'Bearer $accessToken',
        'Content-Type': 'application/xml',
      };
    } else if (username != null && password != null) {
      final credentials = base64Encode(utf8.encode('$username:$password'));
      return {
        'Authorization': 'Basic $credentials',
        'Content-Type': 'application/xml',
      };
    }
    return {'Content-Type': 'application/xml'};
  }

  // Fetch all events from calendar
  Future<List<CalDAVEvent>> fetchEvents({
    required DateTime start,
    required DateTime end,
  }) async {
    const query = '''<?xml version="1.0" encoding="utf-8" ?>
<C:calendar-query xmlns:C="urn:ietf:params:xml:ns:caldav">
  <D:prop xmlns:D="DAV:">
    <D:getetag/>
    <C:calendar-data/>
  </D:prop>
  <C:filter>
    <C:comp-filter name="VCALENDAR">
      <C:comp-filter name="VEVENT">
        <C:time-range start="$TIME_START" end="$TIME_END"/>
      </C:comp-filter>
    </C:comp-filter>
  </C:filter>
</C:calendar-query>''';

    // Format timestamps for CalDAV (RFC3339)
    final timeStart = _formatDateTime(start);
    final timeEnd = _formatDateTime(end);
    final finalQuery = query
        .replaceFirst('$TIME_START', timeStart)
        .replaceFirst('$TIME_END', timeEnd);

    try {
      final response = await http.Request(
        'REPORT',
        Uri.parse(baseUrl),
      )
        ..headers.addAll(_authHeaders)
        ..body = finalQuery;

      final streamedResponse = await http.Client().send(response);
      final responseBody = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 200) {
        return _parseCalDAVResponse(responseBody);
      } else {
        throw Exception('CalDAV error: ${streamedResponse.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to fetch events: $e');
    }
  }

  // Create a new event
  Future<CalDAVEvent> createEvent({
    required String title,
    required String description,
    required DateTime start,
    required DateTime end,
    Map<String, dynamic>? extra,
  }) async {
    final icalData = _buildICalendar(
      title: title,
      description: description,
      start: start,
      end: end,
      extra: extra,
    );

    try {
      final response = await http.put(
        Uri.parse('$baseUrl/${_generateUID()}.ics'),
        headers: _authHeaders,
        body: icalData,
      );

      if (response.statusCode == 201) {
        return CalDAVEvent(
          href: response.headers['etag'] ?? '',
          etag: response.headers['etag'] ?? '',
          data: icalData,
        );
      } else {
        throw Exception('Failed to create event: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to create event: $e');
    }
  }

  // Update existing event
  Future<void> updateEvent({
    required String href,
    required String etag,
    required String icalData,
  }) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/$href'),
        headers: {
          ..._authHeaders,
          'If-Match': etag,
        },
        body: icalData,
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to update event: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to update event: $e');
    }
  }

  // Delete event
  Future<void> deleteEvent({
    required String href,
    required String etag,
  }) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/$href'),
        headers: {
          ..._authHeaders,
          'If-Match': etag,
        },
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to delete event: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to delete event: $e');
    }
  }

  // Parse CalDAV XML response
  List<CalDAVEvent> _parseCalDAVResponse(String xml) {
    // Simplified parser - in production, use xml package
    final events = <CalDAVEvent>[];
    // TODO: Implement proper XML parsing
    return events;
  }

  // Build iCalendar format (RFC5545)
  String _buildICalendar({
    required String title,
    required String description,
    required DateTime start,
    required DateTime end,
    Map<String, dynamic>? extra,
  }) {
    final uid = _generateUID();
    final now = DateTime.now().toUtc();

    return '''BEGIN:VCALENDAR
VERSION:2.0
PRODID:-//LifeOps//LifeOps Mobile//EN
BEGIN:VEVENT
UID:$uid
DTSTAMP:${_formatICalDateTime(now)}
DTSTART:${_formatICalDateTime(start.toUtc())}
DTEND:${_formatICalDateTime(end.toUtc())}
SUMMARY:$title
DESCRIPTION:$description
${extra != null && extra['priority'] != null ? 'PRIORITY:${_mapPriorityToICal(extra['priority'])}' : ''}
END:VEVENT
END:VCALENDAR''';
  }

  // Format datetime to iCalendar format
  String _formatICalDateTime(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}'
           '${dt.month.toString().padLeft(2, '0')}'
           '${dt.day.toString().padLeft(2, '0')}T'
           '${dt.hour.toString().padLeft(2, '0')}'
           '${dt.minute.toString().padLeft(2, '0')}'
           '${dt.second.toString().padLeft(2, '0')}Z';
  }

  // Format datetime to CalDAV time-range format
  String _formatDateTime(DateTime dt) {
    return dt.toIso8601String();
  }

  // Generate unique ID
  String _generateUID() {
    return '${DateTime.now().millisecondsSinceEpoch}_${DateTime.now().toUtc().toIso8601String()}@lifeops';
  }

  // Map priority to iCalendar format (1-9, where 1 is highest)
  int _mapPriorityToICal(String priority) {
    switch (priority) {
      case 'P0':
        return 1;
      case 'P1':
        return 3;
      case 'P2':
        return 5;
      case 'P3':
        return 7;
      default:
        return 5;
    }
  }

  // Map iCalendar priority to internal format
  String _mapICalPriority(int priority) {
    if (priority <= 2) return 'P0';
    if (priority <= 4) return 'P1';
    if (priority <= 6) return 'P2';
    return 'P3';
  }
}

class CalDAVEvent {
  final String href;
  final String etag;
  final String data;

  CalDAVEvent({
    required this.href,
    required this.etag,
    required this.data,
  });
}

// Sync Engine for two-way synchronization
class SyncEngine {
  final AppDatabase db;
  final CalDAVSyncService caldav;

  SyncEngine({required this.db, required this.caldav});

  Future<SyncResult> sync({required int calendarId}) async {
    int eventsProcessed = 0;
    int conflicts = 0;

    try {
      // 1. Get calendar info
      final calendars = await db.getActiveCalendars();
      final calendar = calendars.firstWhere((c) => c.id == calendarId);

      // 2. Fetch remote changes
      final remoteEvents = await caldav.fetchEvents(
        start: calendar.lastSync ?? DateTime.now().subtract(const Duration(days: 30)),
        end: DateTime.now().add(const Duration(days: 365)),
      );

      // 3. Get local changes
      final localTasks = await db.getAllTasks();

      // 4. Detect conflicts (same event modified on both sides)
      for (final task in localTasks) {
        if (task.caldavUri != null) {
          final remoteEvent = remoteEvents.firstWhere(
            (e) => e.href == task.caldavUri,
            orElse: () => CalDAVEvent(href: '', etag: '', data: ''),
          );

          if (remoteEvent.href.isNotEmpty && remoteEvent.etag != task.caldavEtag) {
            // Conflict detected
            conflicts++;
            await _resolveConflict(task, remoteEvent);
          }
        }
      }

      // 5. Push local changes to server
      for (final task in localTasks) {
        if (task.deleted) {
          if (task.caldavUri != null) {
            await caldav.deleteEvent(
              href: task.caldavUri!,
              etag: task.caldavEtag!,
            );
            eventsProcessed++;
          }
        } else if (task.caldavUri == null) {
          // New local task, create on server
          final event = await caldav.createEvent(
            title: task.title,
            description: task.description ?? '',
            start: task.startTime,
            end: task.endTime,
            extra: {'priority': task.priority},
          );
          await db.updateTask(
            task.copyWith(
              caldavUri: event.href,
              caldavEtag: event.etag,
              syncedAt: DateTime.now(),
            ),
          );
          eventsProcessed++;
        } else if (task.lastModified.isAfter(task.syncedAt ?? DateTime(0))) {
          // Modified local task, update on server
          // TODO: Implement update logic
          eventsProcessed++;
        }
      }

      // 6. Pull remote changes
      // TODO: Implement pull logic

      // 7. Update sync timestamp
      final now = DateTime.now();
      await db.updateCalendar(
        calendar.copyWith(lastSync: now),
      );

      // 8. Log sync
      await db.addSyncLog(
        SyncLogsCompanion(
          calendarId: Value(calendarId),
          direction: const Value('two_way'),
          status: const Value('success'),
          eventsProcessed: Value(eventsProcessed),
          timestamp: Value(now),
        ),
      );

      return SyncResult(
        success: true,
        eventsProcessed: eventsProcessed,
        conflicts: conflicts,
      );
    } catch (e) {
      // Log error
      await db.addSyncLog(
        SyncLogsCompanion(
          calendarId: Value(calendarId),
          direction: const Value('two_way'),
          status: const Value('error'),
          eventsProcessed: Value(eventsProcessed),
          errorMessage: Value(e.toString()),
          timestamp: Value(DateTime.now()),
        ),
      );

      return SyncResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  Future<void> _resolveConflict(Task local, CalDAVEvent remote) async {
    // Constitution-based conflict resolution
    if (local.priority == 'P0') {
      // P0 is immutable, keep local
      return;
    }

    if (local.priority == 'P1') {
      // P1 cannot be fragmented, check if remote fragments it
      // TODO: Parse remote event and check duration
      return;
    }

    // For P2/P3, the most recent modification wins
    final timeSinceLocalModify = DateTime.now().difference(local.lastModified);
    if (timeSinceLocalModify.inHours < 1) {
      // Local wins if modified within last hour
      return;
    }

    // TODO: Implement remote wins logic
  }
}

class SyncResult {
  final bool success;
  final int eventsProcessed;
  final int conflicts;
  final String? error;

  SyncResult({
    required this.success,
    this.eventsProcessed = 0,
    this.conflicts = 0,
    this.error,
  });
}
