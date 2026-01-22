import 'package:flutter_test/flutter_test.dart';
import 'package:lifeops_mobile/models/database.dart';
import 'package:lifeops_mobile/providers/task_provider.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:drift/drift.dart';

@GenerateMocks([AppDatabase])
import 'task_provider_test.mocks.dart';

void main() {
  group('TaskProvider', () {
    late TaskNotifier notifier;
    late MockAppDatabase mockDb;

    setUp(() {
      mockDb = MockAppDatabase();
      notifier = TaskNotifier(mockDb);
    });

    test('should create task successfully', () async {
      final task = TasksCompanion(
        title: const Value('Test Task'),
        description: const Value('Test Description'),
        startTime: const Value(DateTime(2025, 1, 22, 10, 0)),
        endTime: const Value(DateTime(2025, 1, 22, 11, 0)),
        priority: const Value('P1'),
        status: const Value('pending'),
      );

      when(mockDb.addTask(any)).thenAnswer((_) async => 1);
      await notifier.addTask(task);

      verify(mockDb.addTask(task)).called(1);
    });

    test('should update task status', () async {
      when(mockDb.updateTaskStatus(any, any)).thenAnswer((_) async => 1);

      await notifier.toggleTaskStatus(1, 'pending');

      verify(mockDb.updateTaskStatus(1, 'completed')).called(1);
    });

    test('should delete task', () async {
      when(mockDb.deleteTask(any)).thenAnswer((_) async => 1);

      await notifier.deleteTask(1);

      verify(mockDb.deleteTask(1)).called(1);
    });

    test('should return correct color for P0 priority', () {
      expect(notifier.getPriorityColor('P0'), Colors.red);
    });

    test('should return correct color for P1 priority', () {
      expect(notifier.getPriorityColor('P1'), Colors.yellow[700]);
    });

    test('should return correct color for P2 priority', () {
      expect(notifier.getPriorityColor('P2'), Colors.blue);
    });

    test('should return correct color for P3 priority', () {
      expect(notifier.getPriorityColor('P3'), Colors.green);
    });
  });
}
