import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:drift/drift.dart';
import '../models/database.dart';

part 'calendar_provider.g.dart';

@riverpod
class CalendarNotifier extends _$CalendarNotifier {
  @override
  Future<List<Calendar>> build() async {
    final db = await getDatabase();
    return db.getActiveCalendars();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final db = await getDatabase();
      return db.getActiveCalendars();
    });
  }

  Future<void> addCalendar({
    required String name,
    required String provider,
    required String caldavUrl,
    String? username,
    String? accessToken,
    String? refreshToken,
  }) async {
    final db = await getDatabase();
    final calendar = CalendarsCompanion(
      name: Value(name),
      provider: Value(provider),
      caldavUrl: Value(caldavUrl),
      username: Value(username),
      accessToken: Value(accessToken),
      refreshToken: Value(refreshToken),
      isActive: const Value(true),
    );

    await db.addCalendar(calendar);
    await refresh();
  }

  Future<void> updateCalendar({
    required int id,
    String? displayName,
    String? color,
    bool? isActive,
    DateTime? lastSync,
  }) async {
    final db = await getDatabase();
    final calendars = await db.getActiveCalendars();
    final calendar = calendars.firstWhere((c) => c.id == id);

    // Build updated calendar object with Value wrappers
    Calendar updated = calendar;
    if (displayName != null) {
      updated = updated.copyWith(displayName: Value(displayName));
    }
    if (color != null) {
      updated = updated.copyWith(color: Value(color));
    }
    if (lastSync != null) {
      updated = updated.copyWith(lastSync: Value(lastSync));
    }

    await db.updateCalendar(updated);
    await refresh();
  }

  Future<void> removeCalendar(int id) async {
    final db = await getDatabase();
    final calendars = await db.getActiveCalendars();
    final calendar = calendars.firstWhere((c) => c.id == id);

    await db.updateCalendar(
      calendar.copyWith(isActive: false),
    );
    await refresh();
  }

  Future<void> updateLastSync(int calendarId) async {
    final db = await getDatabase();
    final calendars = await db.getActiveCalendars();
    final calendar = calendars.firstWhere((c) => c.id == calendarId);

    final updated = calendar.copyWith(lastSync: Value(DateTime.now()));
    await db.updateCalendar(updated);
    await refresh();
  }
}

// Supported CalDAV providers
@riverpod
List<CalDAVProvider> caldavProviders(Ref ref) {
  return [
    CalDAVProvider(
      id: 'google',
      name: 'Google Calendar',
      icon: '📅',
      authType: CalDAVAuthType.oauth2,
      discoveryUrl: 'https://apidata.googleusercontent.com/caldav/v2/',
      instructions: 'Sign in with your Google account to sync with Google Calendar',
      scopes: ['https://www.googleapis.com/auth/calendar'],
    ),
    CalDAVProvider(
      id: 'apple',
      name: 'Apple iCloud',
      icon: '🍎',
      authType: CalDAVAuthType.basic,
      discoveryUrl: 'https://caldav.icloud.com/',
      instructions: 'Use an app-specific password from iCloud settings',
      usernameHint: 'your-email@example.com',
      passwordHint: 'App-specific password from iCloud',
    ),
    CalDAVProvider(
      id: 'outlook',
      name: 'Microsoft Outlook',
      icon: '📊',
      authType: CalDAVAuthType.oauth2,
      discoveryUrl: 'https://outlook.office.com/api/v2.0/',
      instructions: 'Sign in with your Microsoft account to sync with Outlook',
      scopes: ['https://outlook.office.com/Calendars.ReadWrite'],
    ),
    CalDAVProvider(
      id: 'nextcloud',
      name: 'Nextcloud',
      icon: '☁️',
      authType: CalDAVAuthType.basic,
      discoveryUrl: '/.well-known/caldav',
      instructions: 'Enter your Nextcloud server URL and credentials',
      usernameHint: 'Username',
      passwordHint: 'Password or app password',
    ),
    CalDAVProvider(
      id: 'radicale',
      name: 'Radicale',
      icon: '🔧',
      authType: CalDAVAuthType.basic,
      discoveryUrl: '/.well-known/caldav',
      instructions: 'Enter your Radicale server URL and credentials',
      usernameHint: 'Username',
      passwordHint: 'Password',
    ),
  ];
}

class CalDAVProvider {
  final String id;
  final String name;
  final String icon;
  final CalDAVAuthType authType;
  final String discoveryUrl;
  final String instructions;
  final List<String>? scopes;
  final String? usernameHint;
  final String? passwordHint;

  CalDAVProvider({
    required this.id,
    required this.name,
    required this.icon,
    required this.authType,
    required this.discoveryUrl,
    required this.instructions,
    this.scopes,
    this.usernameHint,
    this.passwordHint,
  });
}

enum CalDAVAuthType {
  oauth2,
  basic,
}

// Sync state provider
@riverpod
class SyncState extends _$SyncState {
  @override
  SyncStatus build() => const SyncStatus.idle();

  void setSyncing() {
    state = const SyncStatus.syncing();
  }

  void setSuccess({int? eventsProcessed}) {
    state = SyncStatus.success(eventsProcessed: eventsProcessed ?? 0);
  }

  void setError(String error) {
    state = SyncStatus.error(error: error);
  }

  void setIdle() {
    state = const SyncStatus.idle();
  }
}

class SyncStatus {
  final bool isSyncing;
  final bool isSuccess;
  final String? error;
  final int? eventsProcessed;

  const SyncStatus({
    this.isSyncing = false,
    this.isSuccess = false,
    this.error,
    this.eventsProcessed,
  });

  const SyncStatus.syncing()
      : isSyncing = true,
        isSuccess = false,
        error = null,
        eventsProcessed = null;

  const SyncStatus.success({required int eventsProcessed})
      : isSyncing = false,
        isSuccess = true,
        eventsProcessed = eventsProcessed,
        error = null;

  const SyncStatus.error({required String error})
      : isSyncing = false,
        isSuccess = false,
        error = error,
        eventsProcessed = null;

  const SyncStatus.idle()
      : isSyncing = false,
        isSuccess = false,
        error = null,
        eventsProcessed = null;
}
