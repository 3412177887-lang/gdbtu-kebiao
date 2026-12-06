import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/app_config.dart';
import '../models/timetable_state.dart';

class NotificationService {
  /// Fresh channel ID (v2) with Importance.max + vibration + sound so Android
  /// treats class reminders as heads-up banners instead of silent shade items.
  static const String channelId = 'gclass_class_reminder_v2';
  static const String _channelName = '课前上课提醒';
  static const String _channelDesc = '开课前自动横幅弹窗并震动提醒教室与节次';
  static const int _maxPendingNotifications = 56; // Safely below iOS 64 limit

  static final Int64List _vibrationPattern =
      Int64List.fromList([0, 220, 120, 220]);

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  NotificationDetails _buildDetails() {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        _channelName,
        channelDescription: _channelDesc,
        importance: Importance.max,
        priority: Priority.max,
        playSound: true,
        enableVibration: true,
        vibrationPattern: _vibrationPattern,
        visibility: NotificationVisibility.public,
        category: AndroidNotificationCategory.alarm,
        ticker: 'GClass 课刻提醒',
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentSound: true,
      ),
    );
  }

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

      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        await android.createNotificationChannel(
          AndroidNotificationChannel(
            channelId,
            _channelName,
            description: _channelDesc,
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
            vibrationPattern: _vibrationPattern,
            showBadge: true,
          ),
        );
      }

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
          // Older Android or restricted ROM; fallback safely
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

  /// Schedules a single alarm with the strongest wake-up mode permitted:
  /// `alarmClock` (pierces ColorOS/OriginOS/HyperOS background freeze) ->
  /// `exactAllowWhileIdle` -> `inexactAllowWhileIdle`.
  Future<bool> _scheduleWithBestMode({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime fireAt,
    required NotificationDetails details,
    required bool preferAlarmClock,
  }) async {
    final modes = preferAlarmClock
        ? const [
            AndroidScheduleMode.alarmClock,
            AndroidScheduleMode.exactAllowWhileIdle,
            AndroidScheduleMode.inexactAllowWhileIdle,
          ]
        : const [
            AndroidScheduleMode.inexactAllowWhileIdle,
          ];

    for (final mode in modes) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          fireAt,
          details,
          androidScheduleMode: mode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        return true;
      } catch (_) {
        // Try next fallback mode
      }
    }
    return false;
  }

  /// Schedules a one-off test notification 5 seconds from now using system
  /// AlarmClock priority so the user can switch to background or lock screen
  /// and verify heads-up banner + vibration delivery.
  Future<bool> scheduleTestNotification() async {
    if (kIsWeb) return false;
    await init();
    if (!_initialized) return false;
    await requestPermission();

    final useExact = await canScheduleExactAlarms();
    final fireAt = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    final details = _buildDetails();

    final scheduled = await _scheduleWithBestMode(
      id: 9999,
      title: 'GClass 课刻 · 提醒测试成功',
      body: useExact
          ? '系统闹钟级强唤醒已生效，切后台也能准点震动弹窗'
          : '提醒已生效（建议开启精准闹钟与横幅权限）',
      fireAt: fireAt,
      details: details,
      preferAlarmClock: useExact,
    );
    if (scheduled) return true;

    try {
      await _plugin.show(
        9999,
        'GClass 课刻 · 提醒测试成功',
        '通知通道正常，建议同时开启横幅与电池白名单',
        details,
      );
      return true;
    } catch (_) {
      return false;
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
    final leadMinutes = data.reminderMinutesBefore.clamp(5, 60);
    final now = tz.TZDateTime.now(tz.local);
    final today = DateTime(now.year, now.month, now.day);
    final details = _buildDetails();
    var scheduledCount = 0;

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

        final ok = await _scheduleWithBestMode(
          id: 1000 + scheduledCount,
          title: '$leadMinutes分钟后上课：${course.name}',
          body: '${bell.start} · $periodLabel · $room',
          fireAt: notifyAt,
          details: details,
          preferAlarmClock: useExact,
        );
        if (ok) scheduledCount++;
      }
    }

    return scheduledCount;
  }
}
