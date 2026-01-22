import 'package:flutter_test/flutter_test.dart';
import 'package:lifeops/providers/calendar_provider.dart';
import 'package:lifeops/models/database.dart';

void main() {
  group('CalendarProvider', () {
    late CalendarNotifier notifier;

    setUp(() {
      notifier = CalendarNotifier();
    });

    test('should initialize with empty calendars', () {
      expect(notifier.calendars, isEmpty);
      expect(notifier.isLoading, false);
    });

    test('should add Google calendar with OAuth2', () {
      final calendar = CalDAVProvider(
        id: '1',
        name: 'Google Calendar',
        providerType: 'google',
        authType: 'oauth2',
        username: 'user@example.com',
        serverUrl: 'https://apidata.googleusercontent.com',
      );

      notifier.addCalendar(calendar);

      expect(notifier.calendars.length, 1);
      expect(notifier.calendars.first.providerType, 'google');
      expect(notifier.calendars.first.authType, 'oauth2');
    });

    test('should add Apple calendar with basic auth', () {
      final calendar = CalDAVProvider(
        id: '2',
        name: 'iCloud Calendar',
        providerType: 'apple',
        authType: 'basic',
        username: 'user@icloud.com',
        password: 'password',
      );

      notifier.addCalendar(calendar);

      expect(notifier.calendars.length, 1);
      expect(notifier.calendars.first.providerType, 'apple');
      expect(notifier.calendars.first.authType, 'basic');
    });

    test('should remove calendar by id', () {
      final calendar = CalDAVProvider(
        id: '1',
        name: 'Test Calendar',
        providerType: 'google',
        authType: 'oauth2',
        username: 'user@example.com',
      );

      notifier.addCalendar(calendar);
      expect(notifier.calendars.length, 1);

      notifier.removeCalendar('1');
      expect(notifier.calendars.length, 0);
    });

    test('should get correct provider display name', () {
      expect(notifier.getProviderDisplayName('google'), 'Google Calendar');
      expect(notifier.getProviderDisplayName('apple'), 'Apple iCloud');
      expect(notifier.getProviderDisplayName('outlook'), 'Microsoft Outlook');
      expect(notifier.getProviderDisplayName('nextcloud'), 'Nextcloud');
      expect(notifier.getProviderDisplayName('radicale'), 'Radicale');
      expect(notifier.getProviderDisplayName('unknown'), 'Unknown Provider');
    });
  });
}
