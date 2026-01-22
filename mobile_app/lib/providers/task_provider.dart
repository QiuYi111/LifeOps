import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:drift/drift.dart';
import '../models/database.dart';

part 'task_provider.g.dart';

@riverpod
class TaskNotifier extends _$TaskNotifier {
  AppDatabase? _db;

  @override
  Future<List<Task>> build() async {
    _db = await getDatabase();
    return _db!.getAllTasks();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      _db ??= await getDatabase();
      return _db!.getAllTasks();
    });
  }

  Future<void> addTask({
    required String title,
    String? description,
    required String priority,
    required DateTime startTime,
    required DateTime endTime,
    String? recurrence,
  }) async {
    _db ??= await getDatabase();
    final task = TasksCompanion(
      title: Value(title),
      description: Value(description),
      priority: Value(priority),
      startTime: Value(startTime),
      endTime: Value(endTime),
      status: const Value('pending'),
      recurrence: Value(recurrence),
      lastModified: Value(DateTime.now()),
    );

    await _db!.addTask(task);
    await refresh();
  }

  Future<void> updateTaskStatus(int taskId, String status) async {
    _db ??= await getDatabase();
    final tasks = await _db!.getAllTasks();
    final task = tasks.firstWhere((t) => t.id == taskId);
    await _db!.updateTask(
      task.copyWith(
        status: status,
        lastModified: DateTime.now(),
      ),
    );
    await refresh();
  }

  Future<void> softDeleteTask(int taskId) async {
    _db ??= await getDatabase();
    final tasks = await _db!.getAllTasks();
    final task = tasks.firstWhere((t) => t.id == taskId);
    await _db!.updateTask(
      task.copyWith(
        deleted: true,
        lastModified: DateTime.now(),
      ),
    );
    await refresh();
  }

  Future<void> updateTask(Task task) async {
    _db ??= await getDatabase();
    await _db!.updateTask(task.copyWith(lastModified: DateTime.now()));
    await refresh();
  }
}

// Provider for tasks filtered by date
@riverpod
Future<List<Task>> tasksForDate(Ref ref, DateTime date) async {
  final db = await getDatabase();
  return db.getTasksForDate(date);
}

// Provider for tasks filtered by priority
@riverpod
Future<List<Task>> tasksByPriority(Ref ref, String priority) async {
  final db = await getDatabase();
  return db.getTasksByPriority(priority);
}

// Utility to get priority color
String getPriorityColor(String priority) {
  switch (priority) {
    case 'P0':
      return '#F44336'; // Red
    case 'P1':
      return '#FFEB3B'; // Yellow
    case 'P2':
      return '#2196F3'; // Blue
    case 'P3':
      return '#4CAF50'; // Green
    default:
      return '#9E9E9E'; // Grey
  }
}

// Utility to get priority label
String getPriorityLabel(String priority) {
  switch (priority) {
    case 'P0':
      return 'P0: 生存 (不可中断)';
    case 'P1':
      return 'P1: 深度工作 (不可分割)';
    case 'P2':
      return 'P2: 协作 (可调整)';
    case 'P3':
      return 'P3: 浅层工作 (可牺牲)';
    default:
      return priority;
  }
}

// Conflict resolution based on Constitution
bool canModifyTask(Task task, DateTime newStart, DateTime newEnd) {
  // Rule 1: P0 tasks are immutable
  if (task.priority == 'P0') {
    return false;
  }

  // Rule 2: Check for P1 conflicts
  // (Would need to query other P1 tasks in real implementation)

  return true;
}
