import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../../domain/entities/alarm.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/notification_service.dart';
import '../games/math_game_screen.dart';
import '../games/shake_game_screen.dart';
import '../games/qr_game_screen.dart';

/// Fullscreen экран будильника.
/// Нельзя закрыть кнопками "назад" и "домой" — только выполнив игровое задание.
class AlarmRingingScreen extends StatefulWidget {
  final Alarm alarm;

  const AlarmRingingScreen({super.key, required this.alarm});

  @override
  State<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends State<AlarmRingingScreen>
    with WidgetsBindingObserver {
  final AudioPlayer _player = AudioPlayer();
  late Timer _snoozeTimer;
  bool _dismissed = false;
  late DateTime _ringTime;

  @override
  void initState() {
    super.initState();
    _ringTime = DateTime.now();
    WidgetsBinding.instance.addObserver(this);

    // Не даём экрану погаснуть
    WakelockPlus.enable();

    // Принудительно переводим в полноэкранный режим
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

    _playAlarm();

    // Повтор через 2 минуты, если пользователь не выключил
    _snoozeTimer = Timer(
      const Duration(minutes: AppConstants.snoozeMinutes),
      _onSnooze,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _snoozeTimer.cancel();
    _player.dispose();
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  /// Следим за тем, что приложение вернулось на передний план
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_dismissed) {
      // Принудительно восстанавливаем fullscreen если пользователь пытался свернуть
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  Future<void> _playAlarm() async {
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      // Звук из assets/sounds/alarm_sound.mp3
      await _player.play(AssetSource('sounds/alarm_sound.mp3'));
    } catch (_) {
      // Если файл не найден — используем системный beep
    }
  }

  Future<void> _stopAlarm() async {
    await _player.stop();
    _snoozeTimer.cancel();
  }

  void _onSnooze() {
    if (_dismissed) return;
    // Планируем следующее срабатывание через 2 мин
    NotificationService.instance.showSnoozeNotification(widget.alarm);
    _dismissed = true;
    _stopAlarm().then((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _openGame() async {
    await _stopAlarm();

    Widget game;
    switch (widget.alarm.dismissType) {
      case DismissType.math:
        game = MathGameScreen(onSuccess: _dismiss);
      case DismissType.shake:
        game = ShakeGameScreen(onSuccess: _dismiss);
      case DismissType.qr:
        game = QrGameScreen(
          savedCode: widget.alarm.qrCode ?? '',
          onSuccess: _dismiss,
        );
    }

    if (mounted) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => game));

      // Если пользователь нажал "назад" в игре не завершив — снова играем звук
      if (!_dismissed) _playAlarm();
    }
  }

  void _dismiss() {
    _dismissed = true;
    _stopAlarm();
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    // PopScope(canPop: false) — запрещаем закрытие кнопкой "назад"
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              // Анимированная иконка
              _PulsingAlarmIcon(),
              const SizedBox(height: 24),
              // Текущее время
              StreamBuilder<DateTime>(
                stream: Stream.periodic(
                  const Duration(seconds: 1),
                  (_) => DateTime.now(),
                ),
                initialData: DateTime.now(),
                builder: (_, snap) {
                  final now = snap.data!;
                  final h = now.hour.toString().padLeft(2, '0');
                  final m = now.minute.toString().padLeft(2, '0');
                  return Text(
                    '$h:$m',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 80,
                      fontWeight: FontWeight.w100,
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                widget.alarm.name,
                style: const TextStyle(color: Colors.white60, fontSize: 22),
              ),
              const Spacer(),
              // Кнопка выключения (запускает игру)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                    backgroundColor: Colors.redAccent,
                  ),
                  icon: _gameIcon(widget.alarm.dismissType),
                  label: Text(
                    'Выключить: ${widget.alarm.dismissType.label}',
                    style: const TextStyle(fontSize: 18),
                  ),
                  onPressed: _openGame,
                ),
              ),
              const SizedBox(height: 16),
              // Счётчик до авто-повтора
              _SnoozeCountdown(ringTime: _ringTime),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gameIcon(DismissType type) {
    switch (type) {
      case DismissType.math:
        return const Icon(Icons.calculate);
      case DismissType.shake:
        return const Icon(Icons.vibration);
      case DismissType.qr:
        return const Icon(Icons.qr_code_scanner);
    }
  }
}

class _PulsingAlarmIcon extends StatefulWidget {
  @override
  State<_PulsingAlarmIcon> createState() => _PulsingAlarmIconState();
}

class _PulsingAlarmIconState extends State<_PulsingAlarmIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _scale = Tween(begin: 0.9, end: 1.1).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: const Icon(Icons.alarm, size: 100, color: Colors.redAccent),
    );
  }
}

class _SnoozeCountdown extends StatefulWidget {
  final DateTime ringTime;
  const _SnoozeCountdown({required this.ringTime});

  @override
  State<_SnoozeCountdown> createState() => _SnoozeCountdownState();
}

class _SnoozeCountdownState extends State<_SnoozeCountdown> {
  late Timer _timer;
  int _secondsLeft = AppConstants.snoozeMinutes * 60;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final elapsed = DateTime.now().difference(widget.ringTime).inSeconds;
      final left = AppConstants.snoozeMinutes * 60 - elapsed;
      if (mounted) setState(() => _secondsLeft = left.clamp(0, 9999));
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = _secondsLeft ~/ 60;
    final s = _secondsLeft % 60;
    return Text(
      'Повтор через ${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}',
      style: const TextStyle(color: Colors.white38, fontSize: 14),
    );
  }
}
