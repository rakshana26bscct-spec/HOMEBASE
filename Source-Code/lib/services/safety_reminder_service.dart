import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

class SafetyReminderService {
  SafetyReminderService._();

  static final instance = SafetyReminderService._();
  static const enabledPreferenceKey = 'homebase.safety_reminder_enabled';
  static const hourPreferenceKey = 'homebase.safety_reminder_hour';
  static const minutePreferenceKey = 'homebase.safety_reminder_minute';
  static const _notificationId = 7401;
  static const _channelId = 'homebase_safety_reminders';
  static const _channelName = 'Safety reminders';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  bool get isSupported => defaultTargetPlatform == TargetPlatform.android;

  Future<void> _initialize() async {
    if (_isInitialized) return;
    if (!isSupported) {
      throw UnsupportedError('Safety reminders are available on Android.');
    }

    timezone_data.initializeTimeZones();
    final localTimezone = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(
      timezone.getLocation(localTimezone.name),
    );
    final initialized = await _notifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    if (initialized == false) {
      throw StateError('HOMEBASE could not initialize safety reminders.');
    }
    _isInitialized = true;
  }

  Future<bool> requestPermission() async {
    await _initialize();
    final androidNotifications = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    return await androidNotifications?.requestNotificationsPermission() ??
        false;
  }

  Future<void> scheduleDaily({
    required int hour,
    required int minute,
    required int pendingHazardCount,
  }) async {
    await _initialize();
    if (pendingHazardCount <= 0) {
      await _notifications.cancel(_notificationId);
      return;
    }

    final now = timezone.TZDateTime.now(timezone.local);
    var scheduledTime = timezone.TZDateTime(
      timezone.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduledTime.isAfter(now)) {
      scheduledTime = timezone.TZDateTime(
        timezone.local,
        now.year,
        now.month,
        now.day + 1,
        hour,
        minute,
      );
    }

    await _notifications.zonedSchedule(
      _notificationId,
      'HOMEBASE safety check-in',
      '$pendingHazardCount safety ${pendingHazardCount == 1 ? 'improvement needs' : 'improvements need'} attention.',
      scheduledTime,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription:
              'Daily reminders about pending home safety improvements.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancel() async {
    if (!_isInitialized) return;
    await _notifications.cancel(_notificationId);
  }
}
