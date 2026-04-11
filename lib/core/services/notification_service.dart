import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'dart:typed_data';
import '../../domain/entities/alarm.dart';
import '../constants/app_constants.dart';

/// Колбэк при нажатии на уведомление (вызывается в background isolate).
/// Должен быть top-level функцией.
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  // Логика обработки нажатия в фоне при необходимости
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// Вызвать один раз при старте приложения
  Future<void> initialize() async {
    tz_data.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    await _createAlarmChannel();
  }

  Future<void> _createAlarmChannel() async {
    // Vibration pattern: пауза 0мс, вибрация 500мс x5
    final vibrationPattern = Int64List.fromList([0, 500, 200, 500, 200, 500]);

    final androidChannel = AndroidNotificationChannel(
      AppConstants.alarmChannelId,
      AppConstants.alarmChannelName,
      description: AppConstants.alarmChannelDesc,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      vibrationPattern: vibrationPattern,
      // Позволяет показывать fullscreen intent
      enableLights: true,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);
  }

  /// Запланировать будильник
  Future<void> scheduleAlarm(Alarm alarm) async {
    if (!alarm.isEnabled) return;

    final now = DateTime.now();

    for (final weekday in alarm.weekdays) {
      // weekday: 1=Пн, 7=Вс (Dart DateTime convention)
      final scheduledDate = _nextWeekdayTime(
        weekday: weekday,
        hour: alarm.hour,
        minute: alarm.minute,
        from: now,
      );

      final tzScheduled = tz.TZDateTime.from(scheduledDate, tz.local);
      final notifId = _notifId(alarm.id, weekday);

      await _plugin.zonedSchedule(
        notifId,
        '⏰ ${alarm.name}',
        'Нажмите, чтобы выключить будильник',
        tzScheduled,
        _buildNotificationDetails(alarm),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: alarm.id,
      );
    }
  }

  /// Отменить все уведомления будильника
  Future<void> cancelAlarm(Alarm alarm) async {
    for (final weekday in alarm.weekdays) {
      await _plugin.cancel(_notifId(alarm.id, weekday));
    }
  }

  /// Показать немедленное уведомление будильника (для повтора через 2 мин)
  Future<void> showSnoozeNotification(Alarm alarm) async {
    final snoozedTime = DateTime.now()
        .add(const Duration(minutes: AppConstants.snoozeMinutes));
    final tzSnoozed = tz.TZDateTime.from(snoozedTime, tz.local);

    await _plugin.zonedSchedule(
      _notifId(alarm.id, 99), // отдельный id для snooze
      '⏰ ${alarm.name} (повтор)',
      'Нажмите, чтобы выключить будильник',
      tzSnoozed,
      _buildNotificationDetails(alarm),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: alarm.id,
    );
  }

  NotificationDetails _buildNotificationDetails(Alarm alarm) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        AppConstants.alarmChannelId,
        AppConstants.alarmChannelName,
        channelDescription: AppConstants.alarmChannelDesc,
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,   // ключевой флаг для fullscreen
        ongoing: true,            // нельзя смахнуть
        autoCancel: false,
        sound: const RawResourceAndroidNotificationSound('alarm_sound'),
        playSound: true,
        enableVibration: true,
        ticker: 'Будильник: ${alarm.name}',
      ),
    );
  }

  void _onNotificationResponse(NotificationResponse response) {
    // Открытие приложения обрабатывается через route в main.dart
  }

  /// Уникальный int id = base + weekday (1-7)
  int _notifId(String alarmId, int weekday) {
    // Берём последние 4 цифры hashCode + weekday чтобы уместиться в int
    return (alarmId.hashCode.abs() % 100000) * 10 + weekday;
  }

  /// Следующее вхождение указанного дня недели и времени, начиная с [from]
  DateTime _nextWeekdayTime({
    required int weekday,
    required int hour,
    required int minute,
    required DateTime from,
  }) {
    var date = DateTime(from.year, from.month, from.day, hour, minute);
    // Сдвигаем до нужного дня недели
    while (date.weekday != weekday || date.isBefore(from)) {
      date = date.add(const Duration(days: 1));
    }
    return date;
  }

  Future<void> cancelAll() => _plugin.cancelAll();
}
