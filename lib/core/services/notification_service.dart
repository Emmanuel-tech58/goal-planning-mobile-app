import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../../features/goals/data/repositories/goal_repository.dart';
import '../../../features/goals/data/models/goal_model.dart';
import '../../../features/goals/data/models/period_types.dart';
import '../../../features/goals/data/models/plan_model.dart';
import '../database/database_helper.dart';
import 'goal_notification_planner.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  static const int dailyReminderId = 1000;
  static const int testReminderId = 1001;
  static const int deadlineReminderBaseId = 2000;
  static const int maxDailyReminders = 8;
  static const int maxDeadlineReminders = 48;
  static const String _channelId = 'goal_reminders';
  static const String _channelName = 'Goal Reminders';
  static const String _channelDescription =
      'Reminders for incomplete goals, plans, and tasks';
  static const String _notificationIcon = 'app_notification';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final GoalNotificationPlanner _planner = const GoalNotificationPlanner();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz.initializeTimeZones();
    await _configureLocalTimeZone();

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings(_notificationIcon),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _notifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (_) {},
    );

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
      await androidPlugin?.createNotificationChannel(channel);
    }

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    await init();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidPlugin?.requestNotificationsPermission();
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      final iosPlugin = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  }

  Future<void> refreshNotifications() async {
    try {
      await init();

      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('notifications_enabled') ?? true;
      if (!enabled) {
        await cancelGoalReminders();
        return;
      }

      // 1. Fetch data
      final repository = SqliteGoalRepository(DatabaseHelper());
      final goals = await repository.getGoals();

      // 2. Clear existing reminders - batching this if possible, or just cancel what we use
      // Instead of 56 separate awaits, we can just cancel everything and rebuild.
      // This is much faster on the platform channel.
      await _notifications.cancelAll();

      final reminderTimes = _loadReminderTimes(prefs);
      if (reminderTimes.isEmpty) return;

      final notificationPlan = _planner.buildDailyPlan(goals);
      if (notificationPlan == null) return;

      // 3. Reschedule daily reminders
      for (var i = 0; i < reminderTimes.length; i++) {
        final time = reminderTimes[i];
        final planForTime = _planner.buildDailyPlan(goals);
        if (planForTime == null) continue;
        await showDailyReminder(
          id: dailyReminderId + i,
          title: planForTime.title,
          body: planForTime.body,
          hour: time.hour,
          minute: time.minute,
        );
      }

      // 4. Reschedule deadline reminders
      await _scheduleDeadlineReminders(goals);
    } catch (e) {
      debugPrint('NOTIFICATION ERROR: Failed to refresh notifications: $e');
    }
  }

  Future<void> showDailyReminder({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    try {
      await init();
      final scheduledDate = _nextInstanceOfTime(hour, minute);
      debugPrint(
        'NOTIFICATION: Scheduling daily reminder for $scheduledDate. Current local time: ${tz.TZDateTime.now(tz.local)}',
      );

      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: _notificationDetails(body),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'daily-goals',
      );
    } catch (e) {
      debugPrint('NOTIFICATION ERROR: Failed to schedule reminder: $e');
    }
  }

  Future<void> showTestNotification() async {
    try {
      await init();
      final scheduledDate = tz.TZDateTime.now(
        tz.local,
      ).add(const Duration(seconds: 5));

      await _notifications.zonedSchedule(
        id: testReminderId,
        title: 'Test notification',
        body: 'Notifications are live. Your next goal nudge is ready.',
        scheduledDate: scheduledDate,
        notificationDetails: _notificationDetails(
          'Notifications are live. Your next goal nudge is ready.',
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'test-goals',
      );
    } catch (e) {
      debugPrint('NOTIFICATION ERROR: Failed to schedule test reminder: $e');
    }
  }

  Future<void> cancelGoalReminders() async {
    await _notifications.cancelAll();
  }

  Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }

  NotificationDetails _notificationDetails(String expandedText) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        showWhen: true,
        ticker: 'goal reminder',
        icon: _notificationIcon,
        color: const Color(0xFF4F46E5),
        category: AndroidNotificationCategory.reminder,
        styleInformation: BigTextStyleInformation(expandedText),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (!scheduledDate.isAfter(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    return scheduledDate;
  }

  Future<void> _configureLocalTimeZone() async {
    try {
      final timeZoneName =
          (await FlutterTimezone.getLocalTimezone()).identifier;
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      debugPrint('NOTIFICATION: Falling back to UTC timezone: $e');
      tz.setLocalLocation(tz.UTC);
    }
  }

  Future<void> _scheduleDeadlineReminders(List<GoalModel> goals) async {
    final items = _upcomingDeadlineItems(goals).take(maxDeadlineReminders);
    var index = 0;
    for (final item in items) {
      final scheduledDate = _deadlineReminderTime(item.deadline);
      await _notifications.zonedSchedule(
        id: deadlineReminderBaseId + index,
        title: item.title,
        body: item.body,
        scheduledDate: scheduledDate,
        notificationDetails: _notificationDetails(item.body),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'deadline-${item.type}-${item.id}',
      );
      index++;
    }
  }

  List<_DeadlineReminderItem> _upcomingDeadlineItems(List<GoalModel> goals) {
    final today = _dateOnly(DateTime.now());
    final until = today.add(const Duration(days: 7));
    final items = <_DeadlineReminderItem>[];

    for (final goal in goals.where((goal) => !goal.isCompleted)) {
      if (_isWithinWindow(goal.endDate, today, until)) {
        items.add(
          _DeadlineReminderItem(
            id: goal.id,
            type: 'goal',
            deadline: goal.endDate,
            title: 'Goal deadline coming up',
            body:
                '${goal.title} is due ${_friendlyDeadline(goal.endDate)}. Keep it in sight.',
          ),
        );
      }

      for (final plan in goal.plans.where(_isOpenPlan)) {
        if (_isWithinWindow(plan.endDate, today, until)) {
          items.add(
            _DeadlineReminderItem(
              id: plan.id,
              type: 'step',
              deadline: plan.endDate,
              title: 'Step deadline coming up',
              body:
                  '${plan.title} for ${goal.title} is due ${_friendlyDeadline(plan.endDate)}.',
            ),
          );
        }

        for (final task in plan.tasks.where((task) => !task.isCompleted)) {
          final dueDate = task.dueDate ?? plan.endDate;
          if (!_isWithinWindow(dueDate, today, until)) continue;
          items.add(
            _DeadlineReminderItem(
              id: task.id,
              type: 'task',
              deadline: dueDate,
              title: 'Task deadline coming up',
              body:
                  '${task.title} is due ${_friendlyDeadline(dueDate)} in ${plan.title}.',
            ),
          );
        }
      }
    }

    items.sort((a, b) => a.deadline.compareTo(b.deadline));
    return items;
  }

  bool _isOpenPlan(PlanModel plan) {
    return plan.status == PlanStatus.active ||
        plan.status == PlanStatus.adjusted;
  }

  bool _isWithinWindow(DateTime deadline, DateTime today, DateTime until) {
    final date = _dateOnly(deadline);
    return !date.isBefore(today) && !date.isAfter(until);
  }

  tz.TZDateTime _deadlineReminderTime(DateTime deadline) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      deadline.year,
      deadline.month,
      deadline.day,
      9,
    );
    if (!scheduledDate.isAfter(now)) {
      scheduledDate = now.add(const Duration(minutes: 2));
    }
    return scheduledDate;
  }

  String _friendlyDeadline(DateTime deadline) {
    final today = _dateOnly(DateTime.now());
    final date = _dateOnly(deadline);
    if (date == today) return 'today';
    if (date == today.add(const Duration(days: 1))) return 'tomorrow';
    return 'on ${DateFormat('MMM d').format(deadline)}';
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  List<_ReminderTime> _loadReminderTimes(SharedPreferences prefs) {
    final savedTimes = prefs.getStringList('reminder_times');
    if (savedTimes != null) {
      return savedTimes
          .map(_ReminderTime.tryParse)
          .nonNulls
          .take(maxDailyReminders)
          .toList();
    }
    return [
      _ReminderTime(
        hour: prefs.getInt('reminder_hour') ?? 9,
        minute: prefs.getInt('reminder_minute') ?? 0,
      ),
    ];
  }
}

class _DeadlineReminderItem {
  final String id;
  final String type;
  final DateTime deadline;
  final String title;
  final String body;

  const _DeadlineReminderItem({
    required this.id,
    required this.type,
    required this.deadline,
    required this.title,
    required this.body,
  });
}

class _ReminderTime {
  final int hour;
  final int minute;

  const _ReminderTime({required this.hour, required this.minute});

  static _ReminderTime? tryParse(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return _ReminderTime(hour: hour, minute: minute);
  }
}
