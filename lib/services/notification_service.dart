import 'dart:ui';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

@pragma('vm:entry-point')
void backgroundNotificationResponseHandler(NotificationResponse response) {
  if (response.actionId == 'trip_pause_resume') {
    NotificationService.onTripPauseResume?.call();
  } else if (response.actionId == 'trip_stop') {
    NotificationService.onTripStop?.call();
  } else if (response.actionId?.startsWith('habit_done_') ?? false) {
    final habitId = response.actionId!.replaceFirst('habit_done_', '');
    NotificationService.onHabitDone?.call(habitId);
  } else if (response.actionId?.startsWith('reminder_done_') ?? false) {
    final reminderId = response.actionId!.replaceFirst('reminder_done_', '');
    NotificationService.onReminderDone?.call(reminderId);
  }
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static VoidCallback? onTripPauseResume;
  static VoidCallback? onTripStop;
  static Future<void> Function(String habitId)? onHabitDone;
  static Future<void> Function(String reminderId)? onReminderDone;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  Future<void>? _initialization;

  Future<void> init() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    tzdata.initializeTimeZones();
    final timezone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timezone));

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onTap,
      onDidReceiveBackgroundNotificationResponse: backgroundNotificationResponseHandler,
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    final response = launchDetails?.notificationResponse;
    if (launchDetails?.didNotificationLaunchApp == true && response != null) {
      _onTap(response);
    }

    // Android 13+ notification permission
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  void _onTap(NotificationResponse response) {
    if (response.actionId == 'trip_pause_resume') {
      onTripPauseResume?.call();
    } else if (response.actionId == 'trip_stop') {
      onTripStop?.call();
    } else if (response.actionId?.startsWith('habit_done_') ?? false) {
      final habitId = response.actionId!.replaceFirst('habit_done_', '');
      onHabitDone?.call(habitId);
    } else if (response.actionId?.startsWith('reminder_done_') ?? false) {
      final reminderId = response.actionId!.replaceFirst('reminder_done_', '');
      onReminderDone?.call(reminderId);
    }
  }

  Future<void> showInstant({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await init();
    const androidDetails = AndroidNotificationDetails(
      'pocket_hq_general',
      'General',
      channelDescription: 'General Pocket HQ notifications',
      importance: Importance.high,
      priority: Priority.high,
    );

    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(android: androidDetails),
      payload: payload,
    );
  }

  Future<void> showPersistentTrip({
    required int id,
    required String title,
    required String body,
    required bool isPaused,
  }) async {
    await init();
    final androidDetails = AndroidNotificationDetails(
      'pocket_hq_trips',
      'Trip Tracking',
      channelDescription: 'Persistent notification for ongoing trips',
      importance: Importance.low,
      priority: Priority.low,
      ongoing: true,
      autoCancel: false,
      actions: [
        AndroidNotificationAction(
          'trip_pause_resume',
          isPaused ? 'Resume' : 'Pause',
          showsUserInterface: true,
        ),
        const AndroidNotificationAction(
          'trip_stop',
          'Stop',
          showsUserInterface: true,
        ),
      ],
    );

    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(android: androidDetails),
      payload: 'trip_active',
    );
  }

  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String? payload,
    bool startTomorrow = false,
  }) async {
    await init();
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestExactAlarmsPermission();
    await _plugin.cancel(id);

    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (startTomorrow) {
      scheduled = scheduled.add(const Duration(days: 1));
    } else if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final habitId = payload?.replaceFirst('habit:', '') ?? '';
    final androidDetails = AndroidNotificationDetails(
      'pocket_hq_habits',
      'Habit reminders',
      channelDescription: 'Daily reminders for your habits',
      importance: Importance.high,
      priority: Priority.high,
      actions: [
        AndroidNotificationAction(
          'habit_done_$habitId',
          'Mark Done',
          showsUserInterface: false,
        ),
      ],
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: payload,
    );
  }

  // reminder / timer / alarm.
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    String? payload,
  }) async {
    await init();
    final scheduled = tz.TZDateTime.from(when, tz.local);
    if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) {
      return;
    }

    final reminderId = payload?.replaceFirst('reminder:', '') ?? '';
    final androidDetails = AndroidNotificationDetails(
      'pocket_hq_reminders',
      'Reminders',
      channelDescription: 'Timers, alarms, and one-shot reminders',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      actions: [
        AndroidNotificationAction(
          'reminder_done_$reminderId',
          'Complete',
          showsUserInterface: false,
        ),
      ],
    );

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  Future<void> cancel(int id) async {
    await init();
    await _plugin.cancel(id);
  }

  Future<void> cancelWithPayload(String payload) async {
    await init();
    final requests = await _plugin.pendingNotificationRequests();
    for (final request
        in requests.where((request) => request.payload == payload)) {
      await _plugin.cancel(request.id);
    }
  }

  Future<void> cancelWithPayloadPrefix(String prefix) async {
    await init();
    final requests = await _plugin.pendingNotificationRequests();
    for (final request in requests
        .where((request) => request.payload?.startsWith(prefix) ?? false)) {
      await _plugin.cancel(request.id);
    }
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}
