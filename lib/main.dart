import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:workmanager/workmanager.dart';

import 'core/theme/app_theme.dart';
import 'core/providers/theme_provider.dart';
import 'features/goals/presentation/providers/goals_provider.dart';
import 'features/goals/presentation/screens/home_screen.dart';
import 'core/services/notification_service.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    DartPluginRegistrant.ensureInitialized();
    final notifService = NotificationService();
    await notifService.init();
    await notifService.refreshNotifications();
    return true;
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Hive and SharedPreferences are fast — keep these before runApp
  await Hive.initFlutter();
  await Hive.openBox('goals_box');
  final prefs = await SharedPreferences.getInstance();

  // Run the app immediately so the UI thread is free
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const MyApp(),
    ),
  );

  // Notifications and Workmanager run AFTER the app is on screen.
  // This prevents blocking the main thread during startup, which caused
  // ANR crashes on real devices (skipped 700+ frames before first render).
  // We use a small delay to ensure the UI is fully responsive first.
  Future.delayed(const Duration(milliseconds: 500), () {
    _initBackgroundServices();
  });
}

/// Initialises notification scheduling and background task registration.
/// Called after [runApp] so it never blocks the first frame.
Future<void> _initBackgroundServices() async {
  try {
    final notifService = NotificationService();
    await notifService.init();
    await notifService.refreshNotifications();
  } catch (e) {
    debugPrint('Notification init failed: $e');
  }

  try {
    await Workmanager().initialize(callbackDispatcher);
    await Workmanager().registerPeriodicTask(
      'daily-reminder-refresh',
      'refreshNotifications',
      frequency: const Duration(hours: 12),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
    );
  } catch (e) {
    debugPrint('Workmanager init failed: $e');
  }
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'Goals Tracker',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      debugShowCheckedModeBanner: false,
      home: const HomeScreen(),
    );
  }
}
