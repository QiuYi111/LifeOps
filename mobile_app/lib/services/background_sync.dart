import 'package:flutter/material.dart';
import 'package:workmanager/workmanager.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:riverpod/riverpod.dart';
import '../models/database.dart';
import 'caldav_sync.dart';

// Background task dispatcher
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      // Initialize the database
      final db = await getDatabase();

      // Get active calendars
      final calendars = await db.getActiveCalendars();

      if (calendars.isEmpty) {
        return true; // No calendars to sync
      }

      int totalEventsProcessed = 0;

      // Sync each calendar
      for (final calendar in calendars) {
        try {
          final caldav = CalDAVSyncService(
            baseUrl: calendar.caldavUrl,
            username: calendar.username,
            password: calendar.accessToken, // For basic auth
            accessToken: calendar.accessToken, // For OAuth2
          );

          final engine = SyncEngine(db: db, caldav: caldav);
          final result = await engine.sync(calendarId: calendar.id!);

          if (result.success) {
            totalEventsProcessed += result.eventsProcessed;
          }
        } catch (e) {
          // Log error but continue with other calendars
          print('Error syncing calendar ${calendar.name}: $e');
        }
      }

      // Show notification if events were synced
      if (totalEventsProcessed > 0) {
        await _showSyncNotification(totalEventsProcessed);
      }

      return true;
    } catch (e) {
      print('Background sync error: $e');
      return false;
    }
  });
}

class BackgroundSyncService {
  static const String syncTask = 'syncTask';

  static Future<void> initialize() async {
    // Initialize Workmanager
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false, // Set to true for debugging
    );

    // Initialize local notifications
    await _initializeNotifications();

    // Schedule periodic sync
    await schedulePeriodicSync();
  }

  static Future<void> schedulePeriodicSync() async {
    // Sync every 15 minutes
    await Workmanager().registerPeriodicTask(
      syncTask,
      syncTask,
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
    );
  }

  static Future<void> cancelPeriodicSync() async {
    await Workmanager().cancelByUniqueName(syncTask);
  }

  static Future<void> _initializeNotifications() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings(
      requestSoundPermission: true,
      requestBadgePermission: true,
      requestAlertPermission: true,
    );

    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await FlutterLocalNotificationsPlugin().initialize(initializationSettings);
  }

  static Future<void> _showSyncNotification(int eventsProcessed) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'lifeops_sync',
      'LifeOps Sync',
      channelDescription: 'Notifications for calendar sync',
      importance: Importance.low,
      priority: Priority.low,
    );

    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);

    await FlutterLocalNotificationsPlugin().show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      'LifeOps Sync',
      'Synced $eventsProcessed events',
      platformChannelSpecifics,
    );
  }

  static Future<void> triggerImmediateSync() async {
    await Workmanager().registerOneOffTask(
      '${syncTask}_immediate',
      syncTask,
      initialDelay: const Duration(seconds: 5),
      constraints: Constraints(
        networkType: NetworkType.connected,
        requiresBatteryNotLow: true,
      ),
    );
  }
}

// Manual sync trigger for when user explicitly requests sync
Future<bool> performManualSync() async {
  try {
    final db = await getDatabase();
    final calendars = await db.getActiveCalendars();

    if (calendars.isEmpty) {
      return true;
    }

    int totalEventsProcessed = 0;

    for (final calendar in calendars) {
      try {
        final caldav = CalDAVSyncService(
          baseUrl: calendar.caldavUrl,
          username: calendar.username,
          password: calendar.accessToken,
          accessToken: calendar.accessToken,
        );

        final engine = SyncEngine(db: db, caldav: caldav);
        final result = await engine.sync(calendarId: calendar.id!);

        if (result.success) {
          totalEventsProcessed += result.eventsProcessed;
        }
      } catch (e) {
        print('Error syncing calendar ${calendar.name}: $e');
      }
    }

    return totalEventsProcessed > 0;
  } catch (e) {
    print('Manual sync error: $e');
    return false;
  }
}
