import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/services/notification_service.dart';
import 'core/constants/app_constants.dart';
import 'data/models/alarm_model.dart';
import 'data/models/health_data_model.dart';
import 'data/models/goals_model.dart';
import 'data/models/achievement_model.dart';
import 'domain/entities/alarm.dart';
import 'presentation/screens/home/home_screen.dart';
import 'presentation/screens/alarm/alarm_ringing_screen.dart';

/// Top-level callback для android_alarm_manager_plus.
/// Должна быть static / top-level функцией.
@pragma('vm:entry-point')
void alarmCallback(int id) {
  // В фоновом isolate можно показать уведомление.
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ---- Hive ----
  await Hive.initFlutter();
  _registerAdapters();
  await _openBoxes();

  // ---- Notifications ----
  await NotificationService.instance.initialize();

  runApp(
    const ProviderScope(
      child: SmartAlarmApp(),
    ),
  );
}

void _registerAdapters() {
  Hive.registerAdapter(AlarmModelAdapter());
  Hive.registerAdapter(SleepDataAdapter());
  Hive.registerAdapter(ActivityDataAdapter());
  Hive.registerAdapter(DailySummaryAdapter());
  Hive.registerAdapter(GoalsAdapter());
  Hive.registerAdapter(AchievementAdapter());
}

Future<void> _openBoxes() async {
  await Hive.openBox<AlarmModel>(AppConstants.alarmsBox);
  await Hive.openBox<SleepDataModel>('${AppConstants.healthDataBox}_sleep');
  await Hive.openBox<ActivityDataModel>('${AppConstants.healthDataBox}_activity');
  await Hive.openBox<DailySummaryModel>(AppConstants.recoveryBox);
  await Hive.openBox<GoalsModel>(AppConstants.goalsBox);
  await Hive.openBox<AchievementModel>(AppConstants.achievementsBox);
}

class SmartAlarmApp extends StatelessWidget {
  const SmartAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Умный будильник',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      // Роут для fullscreen будильника, вызывается через notification payload
      onGenerateRoute: (settings) {
        if (settings.name == '/alarm_ringing') {
          final alarm = settings.arguments as Alarm;
          return MaterialPageRoute(
            builder: (_) => AlarmRingingScreen(alarm: alarm),
            fullscreenDialog: true,
          );
        }
        return null;
      },
      home: const HomeScreen(),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: brightness,
      ),
      cardTheme: CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: isDark ? 0 : 2,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
