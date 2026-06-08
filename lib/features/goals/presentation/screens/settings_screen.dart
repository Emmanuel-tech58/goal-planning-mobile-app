import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/providers/theme_provider.dart';
import '../../../../core/providers/notification_provider.dart';
import '../../../../core/services/notification_service.dart';
import '../providers/goals_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final notifSettings = ref.watch(notificationSettingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = AppTheme.cardColor(context);
    final borderColor = AppTheme.borderColor(context);
    final textPrimary = AppTheme.textPrimary(context);
    final textSecondary = AppTheme.textSecondary(context);
    final textMuted = AppTheme.textMuted(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Appearance section ──────────────────────────────────────────
          _sectionHeader('Appearance', textMuted),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                _themeOption(
                  context,
                  icon: Icons.light_mode_outlined,
                  label: 'Light',
                  subtitle: 'Clean white background',
                  value: ThemeMode.light,
                  groupValue: themeMode,
                  onChanged: (m) =>
                      ref.read(themeModeProvider.notifier).setTheme(m!),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                Divider(height: 1, color: borderColor),
                _themeOption(
                  context,
                  icon: Icons.dark_mode_outlined,
                  label: 'Dark',
                  subtitle: 'Easy on the eyes at night',
                  value: ThemeMode.dark,
                  groupValue: themeMode,
                  onChanged: (m) =>
                      ref.read(themeModeProvider.notifier).setTheme(m!),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                Divider(height: 1, color: borderColor),
                _themeOption(
                  context,
                  icon: Icons.brightness_auto_outlined,
                  label: 'System Default',
                  subtitle: 'Follows your device setting',
                  value: ThemeMode.system,
                  groupValue: themeMode,
                  onChanged: (m) =>
                      ref.read(themeModeProvider.notifier).setTheme(m!),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ── Notifications section ───────────────────────────────────────
          _sectionHeader('Notifications', textMuted),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  value: notifSettings.enabled,
                  onChanged: (val) => ref
                      .read(notificationSettingsProvider.notifier)
                      .setEnabled(val),
                  activeColor: AppTheme.primaryIndigo,
                  title: Row(
                    children: [
                      Icon(
                        Icons.notifications_outlined,
                        size: 20,
                        color: notifSettings.enabled
                            ? AppTheme.primaryIndigo
                            : textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Daily Reminders',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: textPrimary,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(left: 32),
                    child: Text(
                      'Get notified about active goals',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                  ),
                ),
                if (notifSettings.enabled) ...[
                  Divider(height: 1, color: borderColor),
                  ...[
                    for (var i = 0; i < notifSettings.reminderTimes.length; i++)
                      _reminderTimeTile(
                        context,
                        ref,
                        index: i,
                        time: notifSettings.reminderTimes[i],
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        textMuted: textMuted,
                        borderColor: borderColor,
                        showDivider: i < notifSettings.reminderTimes.length - 1,
                      ),
                  ],
                  Divider(height: 1, color: borderColor),
                  ListTile(
                    enabled:
                        notifSettings.reminderTimes.length <
                        NotificationSettingsNotifier.maxReminderTimes,
                    onTap: () => _addReminderTime(context, ref),
                    leading: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        Icons.add_alarm_rounded,
                        size: 20,
                        color:
                            notifSettings.reminderTimes.length <
                                NotificationSettingsNotifier.maxReminderTimes
                            ? AppTheme.primaryIndigo
                            : textMuted,
                      ),
                    ),
                    title: Text(
                      'Add Reminder Time',
                      style: TextStyle(fontSize: 15, color: textPrimary),
                    ),
                    subtitle: Text(
                      '${notifSettings.reminderTimes.length}/${NotificationSettingsNotifier.maxReminderTimes} times set',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    trailing: Icon(
                      Icons.add_rounded,
                      size: 20,
                      color: AppTheme.primaryIndigo,
                    ),
                  ),
                  Divider(height: 1, color: borderColor),
                  ListTile(
                    onTap: () async {
                      await NotificationService().showTestNotification();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Test notification scheduled for 5 seconds from now',
                            ),
                          ),
                        );
                      }
                    },
                    leading: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        Icons.science_outlined,
                        size: 20,
                        color: textSecondary,
                      ),
                    ),
                    title: Text(
                      'Test Notifications',
                      style: TextStyle(fontSize: 15, color: textPrimary),
                    ),
                    trailing: Icon(
                      Icons.send_rounded,
                      size: 18,
                      color: AppTheme.primaryIndigo,
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ── App Management section ─────────────────────────────────────
          _sectionHeader('App Management', textMuted),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                ListTile(
                  onTap: () => _showResetConfirmation(context, ref),
                  leading: const Icon(
                    Icons.delete_forever_rounded,
                    color: AppTheme.accentRose,
                  ),
                  title: const Text(
                    'Reset All Data',
                    style: TextStyle(
                      color: AppTheme.accentRose,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    'Permanently delete all goals and progress',
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),

          // ── About section ───────────────────────────────────────────────
          _sectionHeader('About', textMuted),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                _infoTile(
                  icon: Icons.info_outline_rounded,
                  label: 'Version',
                  value: '1.0.0',
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  borderColor: borderColor,
                  showDivider: true,
                ),
                _infoTile(
                  icon: Icons.code_rounded,
                  label: 'Developer',
                  value: 'Goals Tracker Team',
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  borderColor: borderColor,
                  showDivider: true,
                ),
                _infoTile(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy Policy',
                  value: 'Local Only',
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  borderColor: borderColor,
                  showDivider: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          const SizedBox(height: 16),
          // Current theme indicator
          Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isDark ? Icons.dark_mode : Icons.light_mode,
                  size: 14,
                  color: textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  isDark ? 'Dark mode active' : 'Light mode active',
                  style: TextStyle(fontSize: 12, color: textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _reminderTimeTile(
    BuildContext context,
    WidgetRef ref, {
    required int index,
    required TimeOfDay time,
    required Color textPrimary,
    required Color textSecondary,
    required Color textMuted,
    required Color borderColor,
    required bool showDivider,
  }) {
    return Column(
      children: [
        ListTile(
          onTap: () => _editReminderTime(context, ref, index, time),
          leading: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Icon(Icons.access_time, size: 20, color: textSecondary),
          ),
          title: Text(
            'Reminder ${index + 1}',
            style: TextStyle(fontSize: 15, color: textPrimary),
          ),
          subtitle: Text(
            'Daily goal check-in',
            style: TextStyle(fontSize: 12, color: textSecondary),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                time.format(context),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryIndigo,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.arrow_forward_ios_rounded, size: 14, color: textMuted),
              if (index > 0) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Remove reminder',
                  icon: Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: textSecondary,
                  ),
                  onPressed: () => ref
                      .read(notificationSettingsProvider.notifier)
                      .removeReminderTime(index),
                ),
              ],
            ],
          ),
        ),
        if (showDivider) Divider(height: 1, color: borderColor),
      ],
    );
  }

  Future<void> _addReminderTime(BuildContext context, WidgetRef ref) async {
    final settings = ref.read(notificationSettingsProvider);
    if (settings.reminderTimes.length >=
        NotificationSettingsNotifier.maxReminderTimes) {
      return;
    }

    final initialTime = settings.reminderTimes.isEmpty
        ? TimeOfDay.now()
        : settings.reminderTimes.last;
    final time = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (time != null) {
      await ref
          .read(notificationSettingsProvider.notifier)
          .addReminderTime(time);
    }
  }

  Future<void> _editReminderTime(
    BuildContext context,
    WidgetRef ref,
    int index,
    TimeOfDay initialTime,
  ) async {
    final time = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (time != null) {
      await ref
          .read(notificationSettingsProvider.notifier)
          .updateReminderTime(index, time);
    }
  }

  void _showResetConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Data?'),
        content: const Text(
          'This action cannot be undone. All your goals, plans, and progress will be permanently deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ref.read(goalsProvider.notifier).resetAllData();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All data has been reset')),
                );
              }
            },
            child: const Text(
              'Reset Everything',
              style: TextStyle(color: AppTheme.accentRose),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12, top: 8),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: color,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _themeOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String subtitle,
    required ThemeMode value,
    required ThemeMode groupValue,
    required ValueChanged<ThemeMode?> onChanged,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final isSelected = value == groupValue;
    return InkWell(
      onTap: () => onChanged(value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.primaryIndigo.withValues(alpha: 0.1)
                    : AppTheme.scaffoldBg(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.primaryIndigo.withValues(alpha: 0.2)
                      : Colors.transparent,
                ),
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected ? AppTheme.primaryIndigo : textSecondary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.w500,
                      color: isSelected ? AppTheme.primaryIndigo : textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: textSecondary),
                  ),
                ],
              ),
            ),
            Radio<ThemeMode>(
              value: value,
              groupValue: groupValue,
              onChanged: onChanged,
              activeColor: AppTheme.primaryIndigo,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoTile({
    required IconData icon,
    required String label,
    required String value,
    required Color textPrimary,
    required Color textSecondary,
    required Color borderColor,
    required bool showDivider,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryIndigo.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: AppTheme.primaryIndigo),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: textPrimary,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (showDivider) Divider(height: 1, color: borderColor),
      ],
    );
  }
}
