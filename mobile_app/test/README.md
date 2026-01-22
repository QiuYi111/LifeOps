# LifeOps Mobile App Tests

This directory contains all tests for the LifeOps mobile application.

## Test Structure

```
test/
├── providers/           # Unit tests for Riverpod providers
│   ├── task_provider_test.dart
│   └── calendar_provider_test.dart
├── screens/            # Widget tests for UI screens
│   ├── home_screen_test.dart
│   ├── calendar_screen_test.dart
│   └── settings_screen_test.dart
├── services/           # Unit tests for services
│   ├── caldav_sync_test.dart
│   └── oauth2_service_test.dart
└── utils/              # Unit tests for utilities
    └── error_handler_test.dart
```

## Running Tests

### Run all tests
```bash
cd mobile_app
flutter test
```

### Run specific test file
```bash
flutter test test/providers/task_provider_test.dart
```

### Run tests with coverage
```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

## Test Coverage Goals

- **Unit Tests**: 80%+ coverage for business logic
- **Widget Tests**: All major screens and widgets
- **Integration Tests**: End-to-end user flows

## Generating Mocks

For tests that use mocks (via `mockito` or `mocktail`):

```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

## CI/CD Integration

Tests are run automatically:
- On every pull request
- Before merging to main branch
- During release builds

## Writing New Tests

When adding new features:

1. **Unit Tests**: Test business logic in isolation
   - Providers
   - Services
   - Utilities

2. **Widget Tests**: Test UI components
   - Screen layouts
   - User interactions
   - State changes

3. **Integration Tests**: Test complete flows
   - User workflows
   - Sync processes
   - OAuth2 flows

## Test Naming Conventions

- File: `*_test.dart`
- Group: `describe what is being tested`
- Test: `should do X when Y`

Example:
```dart
group('TaskProvider', () {
  test('should add task successfully', () async {
    // Arrange
    final task = TasksCompanion(...);

    // Act
    await notifier.addTask(task);

    // Assert
    verify(mockDb.addTask(task)).called(1);
  });
});
```

## Troubleshooting

### "Mock generation failed"
Run: `flutter pub run build_runner build --delete-conflicting-outputs`

### "Platform not supported in tests"
Use `testWidgets` for widget tests, not `test`

### "Provider not found"
Wrap widget tests in `ProviderScope`
