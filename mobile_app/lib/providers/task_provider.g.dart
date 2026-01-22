// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'task_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$tasksForDateHash() => r'9ef0ca0c914354645074103da4ce86c0d268b918';

/// Copied from Dart SDK
class _SystemHash {
  _SystemHash._();

  static int combine(int hash, int value) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + value);
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int finish(int hash) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    // ignore: parameter_assignments
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}

/// See also [tasksForDate].
@ProviderFor(tasksForDate)
const tasksForDateProvider = TasksForDateFamily();

/// See also [tasksForDate].
class TasksForDateFamily extends Family<AsyncValue<List<Task>>> {
  /// See also [tasksForDate].
  const TasksForDateFamily();

  /// See also [tasksForDate].
  TasksForDateProvider call(
    DateTime date,
  ) {
    return TasksForDateProvider(
      date,
    );
  }

  @override
  TasksForDateProvider getProviderOverride(
    covariant TasksForDateProvider provider,
  ) {
    return call(
      provider.date,
    );
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'tasksForDateProvider';
}

/// See also [tasksForDate].
class TasksForDateProvider extends AutoDisposeFutureProvider<List<Task>> {
  /// See also [tasksForDate].
  TasksForDateProvider(
    DateTime date,
  ) : this._internal(
          (ref) => tasksForDate(
            ref as TasksForDateRef,
            date,
          ),
          from: tasksForDateProvider,
          name: r'tasksForDateProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$tasksForDateHash,
          dependencies: TasksForDateFamily._dependencies,
          allTransitiveDependencies:
              TasksForDateFamily._allTransitiveDependencies,
          date: date,
        );

  TasksForDateProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.date,
  }) : super.internal();

  final DateTime date;

  @override
  Override overrideWith(
    FutureOr<List<Task>> Function(TasksForDateRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: TasksForDateProvider._internal(
        (ref) => create(ref as TasksForDateRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        date: date,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<List<Task>> createElement() {
    return _TasksForDateProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is TasksForDateProvider && other.date == date;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, date.hashCode);

    return _SystemHash.finish(hash);
  }
}

mixin TasksForDateRef on AutoDisposeFutureProviderRef<List<Task>> {
  /// The parameter `date` of this provider.
  DateTime get date;
}

class _TasksForDateProviderElement
    extends AutoDisposeFutureProviderElement<List<Task>> with TasksForDateRef {
  _TasksForDateProviderElement(super.provider);

  @override
  DateTime get date => (origin as TasksForDateProvider).date;
}

String _$tasksByPriorityHash() => r'2254a40c9ce2b949ce45d946e0a7799864ef8fcb';

/// See also [tasksByPriority].
@ProviderFor(tasksByPriority)
const tasksByPriorityProvider = TasksByPriorityFamily();

/// See also [tasksByPriority].
class TasksByPriorityFamily extends Family<AsyncValue<List<Task>>> {
  /// See also [tasksByPriority].
  const TasksByPriorityFamily();

  /// See also [tasksByPriority].
  TasksByPriorityProvider call(
    String priority,
  ) {
    return TasksByPriorityProvider(
      priority,
    );
  }

  @override
  TasksByPriorityProvider getProviderOverride(
    covariant TasksByPriorityProvider provider,
  ) {
    return call(
      provider.priority,
    );
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'tasksByPriorityProvider';
}

/// See also [tasksByPriority].
class TasksByPriorityProvider extends AutoDisposeFutureProvider<List<Task>> {
  /// See also [tasksByPriority].
  TasksByPriorityProvider(
    String priority,
  ) : this._internal(
          (ref) => tasksByPriority(
            ref as TasksByPriorityRef,
            priority,
          ),
          from: tasksByPriorityProvider,
          name: r'tasksByPriorityProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$tasksByPriorityHash,
          dependencies: TasksByPriorityFamily._dependencies,
          allTransitiveDependencies:
              TasksByPriorityFamily._allTransitiveDependencies,
          priority: priority,
        );

  TasksByPriorityProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.priority,
  }) : super.internal();

  final String priority;

  @override
  Override overrideWith(
    FutureOr<List<Task>> Function(TasksByPriorityRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: TasksByPriorityProvider._internal(
        (ref) => create(ref as TasksByPriorityRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        priority: priority,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<List<Task>> createElement() {
    return _TasksByPriorityProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is TasksByPriorityProvider && other.priority == priority;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, priority.hashCode);

    return _SystemHash.finish(hash);
  }
}

mixin TasksByPriorityRef on AutoDisposeFutureProviderRef<List<Task>> {
  /// The parameter `priority` of this provider.
  String get priority;
}

class _TasksByPriorityProviderElement
    extends AutoDisposeFutureProviderElement<List<Task>>
    with TasksByPriorityRef {
  _TasksByPriorityProviderElement(super.provider);

  @override
  String get priority => (origin as TasksByPriorityProvider).priority;
}

String _$taskNotifierHash() => r'b8fddd87f4159126d414ccbd9564253ce2144eb1';

/// See also [TaskNotifier].
@ProviderFor(TaskNotifier)
final taskNotifierProvider =
    AutoDisposeAsyncNotifierProvider<TaskNotifier, List<Task>>.internal(
  TaskNotifier.new,
  name: r'taskNotifierProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$taskNotifierHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$TaskNotifier = AutoDisposeAsyncNotifier<List<Task>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
