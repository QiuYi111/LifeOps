import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/database.dart';
import '../services/ai_service.dart';

part 'database_provider.g.dart';

/// Database provider
@riverpod
Future<AppDatabase> database(DatabaseRef ref) async {
  final dbFolder = await getApplicationDocumentsDirectory();
  final file = File(p.join(dbFolder.path, 'lifeops.db'));
  return AppDatabase(NativeDatabase.createInBackground(file));
}

/// Active tasks provider
@riverpod
Future<List<Task>> activeTasks(ActiveTasksRef ref) async {
  final db = await ref.watch(databaseProvider.future);
  return db.getAllTasks();
}

/// Tasks for specific date
@riverpod
Future<List<Task>> tasksForDate(TasksForDateRef ref, DateTime date) async {
  final db = await ref.watch(databaseProvider.future);
  return db.getTasksForDate(date);
}

/// Task manager - handles AI-powered task operations
class TaskManager {
  final Ref ref;
  final AIService aiService;

  TaskManager(this.ref, {required this.aiService});

  /// Process user request through AI and execute
  Future<TaskOperationResult> processRequest(String userInput) async {
    // 1. Parse intent with AI
    final proposal = await aiService.parseUserIntent(userInput);

    // 2. Handle based on intent
    switch (proposal.intent) {
      case 'query':
        return await _handleQuery(proposal);
      case 'add':
        return await _handleAdd(proposal);
      case 'modify':
        return await _handleModify(proposal);
      case 'delete':
        return await _handleDelete(proposal);
      default:
        return TaskOperationResult(
          success: false,
          message: proposal.explanation,
        );
    }
  }

  Future<TaskOperationResult> _handleQuery(TaskProposal proposal) async {
    final db = await ref.read(databaseProvider.future);

    List<Task> tasks;
    switch (proposal.queryType) {
      case 'today':
        tasks = await db.getTasksForDate(DateTime.now());
        break;
      case 'week':
        // Get tasks for next 7 days
        final now = DateTime.now();
        final weekFromNow = now.add(const Duration(days: 7));
        tasks = await db.getAllTasks();
        tasks = tasks.where((t) =>
          t.startTime.isAfter(now) &&
          t.startTime.isBefore(weekFromNow) &&
          !t.deleted
        ).toList();
        break;
      default:
        tasks = await db.getAllTasks();
    }

    if (tasks.isEmpty) {
      return TaskOperationResult(
        success: true,
        message: '📅 **查询结果**\n\n${proposal.explanation}\n\n当前没有任务。',
      );
    }

    final taskList = tasks.map((t) =>
      '• ${_formatTime(t.startTime)} - ${_formatTime(t.endTime)} '
      '**[${t.priority}]** ${t.title}'
    ).join('\n');

    return TaskOperationResult(
      success: true,
      message: '📅 **查询结果**\n\n${proposal.explanation}\n\n**任务列表:**\n$taskList',
      tasks: tasks,
    );
  }

  Future<TaskOperationResult> _handleAdd(TaskProposal proposal) async {
    if (proposal.task == null) {
      return TaskOperationResult(
        success: false,
        message: '❌ 无法识别任务信息',
      );
    }

    final db = await ref.read(databaseProvider.future);

    // Check for Constitution conflicts
    final conflicts = await _checkConflicts(proposal.task!);
    if (conflicts.isNotEmpty) {
      final conflictList = conflicts.map((c) =>
        '• ⚠️ **${c.task.priority}保护**: ${c.task.title}\n'
        '  时间冲突: ${_formatTime(c.task.startTime)} - ${_formatTime(c.task.endTime)}\n'
        '  💡 建议: ${_suggestAlternative(c)}'
      ).join('\n\n');

      return TaskOperationResult(
        success: false,
        message: '🛡️ **Constitution保护触发**\n\n'
          '${proposal.explanation}\n\n'
          '**与以下受保护任务冲突:**\n\n$conflictList\n\n'
          '你的 P0/P1 时间神圣不可侵犯！⚡',
        conflicts: conflicts,
      );
    }

    // No conflicts, add task
    final taskCompanion = proposal.task!.toTasksCompanion();
    final id = await db.addTask(taskCompanion);

    return TaskOperationResult(
      success: true,
      message: '✅ **任务已添加**\n\n'
        '${proposal.explanation}\n\n'
        '**任务详情:**\n'
        '• 标题: ${proposal.task!.title}\n'
        '• 优先级: ${proposal.task!.priority}\n'
        '• 时间: ${_formatDateTime(proposal.task!.startTime)} - ${_formatDateTime(proposal.task!.endTime)}\n'
        '• 任务ID: $id',
      taskId: id,
    );
  }

  Future<TaskOperationResult> _handleModify(TaskProposal proposal) async {
    // TODO: Implement modify logic
    return TaskOperationResult(
      success: false,
      message: '🔧 **修改功能开发中**\n\n${proposal.explanation}',
    );
  }

  Future<TaskOperationResult> _handleDelete(TaskProposal proposal) async {
    // TODO: Implement delete logic
    return TaskOperationResult(
      success: false,
      message: '🗑️ **删除功能开发中**\n\n${proposal.explanation}',
    );
  }

  /// Check for Constitution conflicts (P0 and P1)
  Future<List<Task>> _checkConflicts(TaskProposalData newTask) async {
    if (newTask.startTime == null || newTask.endTime == null) {
      return [];
    }

    final db = await ref.read(databaseProvider.future);
    final allTasks = await db.getAllTasks();

    // Find overlapping tasks
    final conflicts = allTasks.where((existing) {
      if (existing.deleted) return false;

      // Check time overlap
      final overlaps = _isOverlapping(
        newTask.startTime!,
        newTask.endTime!,
        existing.startTime,
        existing.endTime,
      );

      // Only protect P0 and P1
      return overlaps && (existing.priority == 'P0' || existing.priority == 'P1');
    }).toList();

    return conflicts;
  }

  bool _isOverlapping(DateTime start1, DateTime end1, DateTime start2, DateTime end2) {
    return start1.isBefore(end2) && end1.isAfter(start2);
  }

  String _suggestAlternative(Task conflict) {
    // Suggest moving to end of conflicting task
    final suggestionTime = conflict.endTime.add(const Duration(minutes: 15));
    return '可以安排在 ${_formatTime(suggestionTime)} 之后';
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '待定';
    return '${dt.month}月${dt.day}日 ${_formatTime(dt)}';
  }
}

/// Task operation result
class TaskOperationResult {
  final bool success;
  final String message;
  final int? taskId;
  final List<Task>? tasks;
  final List<Task>? conflicts;

  TaskOperationResult({
    required this.success,
    required this.message,
    this.taskId,
    this.tasks,
    this.conflicts,
  });
}
