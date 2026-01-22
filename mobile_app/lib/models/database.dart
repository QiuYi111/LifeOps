import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'dart:io';

part 'database.g.dart';

@DataClassName('Task')
class Tasks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get priority => text()(); // P0, P1, P2, P3
  DateTimeColumn get startTime => dateTime()();
  DateTimeColumn get endTime => dateTime()();
  TextColumn get status => text()(); // pending, done, cancelled
  TextColumn get recurrence => text().nullable()(); // RFC5545 RRULE
  TextColumn get caldavUri => text().nullable()(); // Remote event URI
  TextColumn get caldavEtag => text().nullable()(); // For sync conflict detection
  DateTimeColumn get lastModified => dateTime()();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
}

@DataClassName('Calendar')
class Calendars extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get provider => text()(); // google, apple, outlook, nextcloud
  TextColumn get displayName => text().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get caldavUrl => text()(); // CalDAV endpoint
  TextColumn get username => text().nullable()(); // For Basic Auth
  TextColumn get accessToken => text().nullable()(); // For OAuth2
  TextColumn get refreshToken => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get lastSync => dateTime().nullable()();
}

@DataClassName('SyncLog')
class SyncLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get calendarId => integer().references(Calendars, #id)();
  TextColumn get direction => text()(); // push, pull, two_way
  TextColumn get status => text()(); // success, error, partial
  IntColumn get eventsProcessed => integer()();
  TextColumn get errorMessage => text().nullable()();
  DateTimeColumn get timestamp => dateTime()();
}

@DriftDatabase(tables: [Tasks, Calendars, SyncLogs])
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor e) : super(e);

  @override
  int get schemaVersion => 1;

  // Task queries
  Future<List<Task>> getAllTasks() => select(tasks).get();
  Future<List<Task>> getTasksForDate(DateTime date) async {
    final start = DateTime(date.year, date.month, date.day);
    final end = start.add(const Duration(days: 1));
    return (select(tasks)
      ..where((t) => t.startTime.isBiggerOrEqualValue(start) &
                      t.startTime.isSmallerThanValue(end) &
                      t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm.asc(t.startTime)])
    ).get();
  }

  Future<List<Task>> getTasksByPriority(String priority) {
    return (select(tasks)
      ..where((t) => t.priority.equals(priority) & t.deleted.equals(false))
      ..orderBy([(t) => OrderingTerm.asc(t.startTime)])
    ).get();
  }

  Future<int> addTask(TasksCompanion task) => into(tasks).insert(task);
  Future<bool> updateTask(Task task) => update(tasks).replace(task);
  Future<int> deleteTask(int id) => (delete(tasks)..where((t) => t.id.equals(id))).go();

  // Calendar queries
  Future<List<Calendar>> getActiveCalendars() {
    return (select(calendars)..where((c) => c.isActive.equals(true))).get();
  }

  Future<int> addCalendar(CalendarsCompanion calendar) => into(calendars).insert(calendar);
  Future<bool> updateCalendar(Calendar calendar) => update(calendars).replace(calendar);

  // Sync log queries
  Future<int> addSyncLog(SyncLogsCompanion log) => into(syncLogs).insert(log);
  Future<List<SyncLog>> getSyncLogsForCalendar(int calendarId) {
    return (select(syncLogs)
      ..where((l) => l.calendarId.equals(calendarId))
      ..orderBy([(l) => OrderingTerm.desc(l.timestamp)])
      ..limit(20)
    ).get();
  }
}

// Database singleton
AppDatabase? _database;

Future<AppDatabase> getDatabase() async {
  if (_database != null) return _database!;
  final dbFolder = await getApplicationDocumentsDirectory();
  final file = File(p.join(dbFolder.path, 'lifeops.db'));
  _database = AppDatabase(NativeDatabase.createInBackground(file));
  return _database!;
}
