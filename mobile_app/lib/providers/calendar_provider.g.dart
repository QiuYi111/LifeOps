// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'calendar_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$caldavProvidersHash() => r'754d5cd858f86000af37557ff4c5fad3d111c3c3';

/// See also [caldavProviders].
@ProviderFor(caldavProviders)
final caldavProvidersProvider =
    AutoDisposeProvider<List<CalDAVProvider>>.internal(
  caldavProviders,
  name: r'caldavProvidersProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$caldavProvidersHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef CaldavProvidersRef = AutoDisposeProviderRef<List<CalDAVProvider>>;
String _$calendarNotifierHash() => r'920dce1fdd9cd185b83d091db52bb0fa8a8f190b';

/// See also [CalendarNotifier].
@ProviderFor(CalendarNotifier)
final calendarNotifierProvider =
    AutoDisposeAsyncNotifierProvider<CalendarNotifier, List<Calendar>>.internal(
  CalendarNotifier.new,
  name: r'calendarNotifierProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$calendarNotifierHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$CalendarNotifier = AutoDisposeAsyncNotifier<List<Calendar>>;
String _$syncStateHash() => r'96159902040c28dabe32993888d6d942ed342d8b';

/// See also [SyncState].
@ProviderFor(SyncState)
final syncStateProvider =
    AutoDisposeNotifierProvider<SyncState, SyncStatus>.internal(
  SyncState.new,
  name: r'syncStateProvider',
  debugGetCreateSourceHash:
      const bool.fromEnvironment('dart.vm.product') ? null : _$syncStateHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$SyncState = AutoDisposeNotifier<SyncStatus>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member
