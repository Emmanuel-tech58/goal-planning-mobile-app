import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/goals/presentation/providers/goals_provider.dart';
import '../services/notification_service.dart';

class NotificationSettings {
  final bool enabled;
  final List<TimeOfDay> reminderTimes;

  NotificationSettings({required this.enabled, required this.reminderTimes});

  NotificationSettings copyWith({
    bool? enabled,
    List<TimeOfDay>? reminderTimes,
  }) {
    return NotificationSettings(
      enabled: enabled ?? this.enabled,
      reminderTimes: reminderTimes ?? this.reminderTimes,
    );
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsNotifier, NotificationSettings>(
      NotificationSettingsNotifier.new,
    );

class NotificationSettingsNotifier extends Notifier<NotificationSettings> {
  static const maxReminderTimes = 8;
  static const _kEnabledKey = 'notifications_enabled';
  static const _kHourKey = 'reminder_hour';
  static const _kMinuteKey = 'reminder_minute';
  static const _kTimesKey = 'reminder_times';

  @override
  NotificationSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return NotificationSettings(
      enabled: prefs.getBool(_kEnabledKey) ?? true,
      reminderTimes: _loadReminderTimes(prefs),
    );
  }

  Future<void> setEnabled(bool enabled) async {
    state = state.copyWith(enabled: enabled);
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_kEnabledKey, enabled);
    if (enabled) {
      await NotificationService().requestPermissions();
    }
    await NotificationService().refreshNotifications();
  }

  Future<void> addReminderTime(TimeOfDay time) async {
    final updated = _sortTimes([...state.reminderTimes, time]);
    final unique = _dedupeTimes(updated);
    if (unique.length > maxReminderTimes) return;
    state = state.copyWith(reminderTimes: unique);
    final prefs = ref.read(sharedPreferencesProvider);
    await _saveReminderTimes(prefs, unique);
    await NotificationService().refreshNotifications();
  }

  Future<void> updateReminderTime(int index, TimeOfDay time) async {
    if (index < 0 || index >= state.reminderTimes.length) return;
    final updated = [...state.reminderTimes]..[index] = time;
    final unique = _dedupeTimes(_sortTimes(updated));
    state = state.copyWith(reminderTimes: unique);
    final prefs = ref.read(sharedPreferencesProvider);
    await _saveReminderTimes(prefs, unique);
    await NotificationService().refreshNotifications();
  }

  Future<void> removeReminderTime(int index) async {
    if (index < 0 || index >= state.reminderTimes.length) return;
    final updated = [...state.reminderTimes]..removeAt(index);
    state = state.copyWith(reminderTimes: updated);
    final prefs = ref.read(sharedPreferencesProvider);
    await _saveReminderTimes(prefs, updated);
    await NotificationService().refreshNotifications();
  }

  List<TimeOfDay> _loadReminderTimes(SharedPreferences prefs) {
    final saved = prefs.getStringList(_kTimesKey);
    if (saved != null) {
      final times = saved.map(_parseTime).nonNulls.toList();
      return times.isEmpty
          ? [_defaultTime(prefs)]
          : _dedupeTimes(_sortTimes(times));
    }
    final migrated = [_defaultTime(prefs)];
    _saveReminderTimes(prefs, migrated);
    return migrated;
  }

  TimeOfDay _defaultTime(SharedPreferences prefs) {
    return TimeOfDay(
      hour: prefs.getInt(_kHourKey) ?? 9,
      minute: prefs.getInt(_kMinuteKey) ?? 0,
    );
  }

  Future<void> _saveReminderTimes(
    SharedPreferences prefs,
    List<TimeOfDay> times,
  ) async {
    await prefs.setStringList(_kTimesKey, times.map(_formatTime).toList());
    if (times.isNotEmpty) {
      await prefs.setInt(_kHourKey, times.first.hour);
      await prefs.setInt(_kMinuteKey, times.first.minute);
    }
  }

  TimeOfDay? _parseTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTime(TimeOfDay time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  List<TimeOfDay> _sortTimes(List<TimeOfDay> times) {
    return [...times]..sort((a, b) {
      final aMinutes = a.hour * 60 + a.minute;
      final bMinutes = b.hour * 60 + b.minute;
      return aMinutes.compareTo(bMinutes);
    });
  }

  List<TimeOfDay> _dedupeTimes(List<TimeOfDay> times) {
    final seen = <String>{};
    return times.where((time) => seen.add(_formatTime(time))).toList();
  }
}
