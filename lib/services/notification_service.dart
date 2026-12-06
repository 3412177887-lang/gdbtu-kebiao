import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/app_config.dart';
import '../models/timetable_state.dart';

class NotificationService {
  static const String _channelId = 'gdbtu_class_reminder';
  static const String _channelName = '课前上课提醒';
  static const String _channelDesc = '开课前自动提醒课程名称、节次与教室';
  static const int _maxPendingNotifications = 56; // Safely below iOS 64 limit

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (kIsWeb || _initialized) return;
    try {
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Shanghai'));

      const androidInit =
          AndroidInitializationSettings('ic_stat_notification');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (_) {
      // Safe fallback in test environments
    }
  }

  Future<bool> requestPermission() async {
    if (kIsWeb) return false;
    await init();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        final granted = await android.requestNotificationsPermission();
        try {
          await android.requestExactAlarmsPermission();
        } catch (_) {
          // Older Android or restricted ROM; fallback to inexact safely
        }
        return granted ?? true;
      }
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      if (ios != null) {
        final granted = await ios.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canScheduleExactAlarms() async {
    if (kIsWeb) return false;
    await init();
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android == null) return true;
      return await android.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Schedules a one-off test notification 5 seconds from now so the user can
  /// verify lock-screen / killed-app notification delivery on their phone.
  Future<bool> scheduleTestNotification() async {
    if (kIsWeb) return false;
    await init();
    if (!_initialized) return false;
    await requestPermission();

    final useExact = await canScheduleExactAlarms();
    final mode = useExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final fireAt = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      ),
    );

    try {
      await _plugin.zonedSchedule(
        9999,
        'GClass 课刻 · 提醒测试成功',
        useExact
            ? '精准定时提醒已生效，杀后台也会准点弹出'
            : '提醒已生效（建议开启精准闹钟以防延迟）',
        fireAt,
        details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
      return true;
    } catch (_) {
      try {
        await _plugin.show(
          9999,
          'GClass 课刻 · 提醒测试成功',
          '通知通道正常，建议同时在设置里开启后台防拦截',
          details,
        );
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  /// Cancels existing reminders and schedules rolling notifications for the next 10 days.
  Future<int> rescheduleAll(
    TimetableData data,
    AppRemoteConfig config,
  ) async {
    if (kIsWeb) return 0;
    await init();
    if (!_initialized) return 0;

    try {
      await _plugin.cancelAll();
    } catch (_) {
      return 0;
    }

    if (!data.reminderEnabled || !data.hasAnyCourses) {
      return 0;
    }

    final useExact = await canScheduleExactAlarms();
    final scheduleMode = useExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final leadMinutes = data.reminderMinutesBefore.clamp(5, 60);
    final now = tz.TZDateTime.now(tz.local);
    final today = DateTime(now.year, now.month, now.day);
    var scheduledCount = 0;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
      ),
    );

    for (var dayOffset = 0; dayOffset < 10; dayOffset++) {
      if (scheduledCount >= _maxPendingNotifications) break;
      final date = today.add(Duration(days: dayOffset));
      final dayCourses = data.coursesForDate(date);

      for (final course in dayCourses) {
        if (scheduledCount >= _maxPendingNotifications) break;
        final bell = config.periodOf(course.startPeriod);
        if (bell == null) continue;

        final parts = bell.start.split(':');
        final hour = int.tryParse(parts[0]) ?? 8;
        final minute = int.tryParse(parts[1]) ?? 0;

        final classStart = tz.TZDateTime(
          tz.local,
          date.year,
          date.month,
          date.day,
          hour,
          minute,
        );
        final notifyAt = classStart.subtract(Duration(minutes: leadMinutes));
        if (!notifyAt.isAfter(now)) continue;

        final room = course.location.isEmpty ? '教室待定' : course.location;
        final periodLabel = course.startPeriod == course.endPeriod
            ? '第${course.startPeriod}节'
            : '${course.startPeriod}-${course.endPeriod}节';

        final id = 1000 + scheduledCount;
        try {
          await _plugin.zonedSchedule(
            id,
            '$leadMinutes分钟后上课：${course.name}',
            '${bell.start} · $periodLabel · $room',
            notifyAt,
            details,
            androidScheduleMode: scheduleMode,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
          scheduledCount++;
        } catch (_) {
          // Fallback to inexact if exact was revoked mid-loop
          try {
            await _plugin.zonedSchedule(
              id,
              '$leadMinutes分钟后上课：${course.name}',
              '${bell.start} · $periodLabel · $room',
              notifyAt,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
            scheduledCount++;
          } catch (_) {
            // Ignore individual scheduling errors on restricted devices
          }
        }
      }
    }

    return scheduledCount;
  }
}
