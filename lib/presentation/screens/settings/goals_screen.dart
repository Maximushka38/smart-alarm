import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/entities/user_goals.dart';
import '../../providers/goals_provider.dart';
import '../../providers/achievement_provider.dart';
import '../../../domain/entities/achievement.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key});

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  late int _steps;
  late double _sleepHours;

  @override
  void initState() {
    super.initState();
    final goals = ref.read(goalsProvider);
    _steps = goals.dailySteps;
    _sleepHours = goals.sleepHours;
  }

  @override
  Widget build(BuildContext context) {
    final achievements = ref.watch(achievementProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Цели')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- Шаги ---
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.directions_walk, color: Colors.green),
                      const SizedBox(width: 8),
                      const Text('Шагов в день',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text(
                        _steps.toString(),
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Slider(
                    value: _steps.toDouble(),
                    min: 1000,
                    max: 20000,
                    divisions: 19,
                    label: _steps.toString(),
                    onChanged: (v) => setState(() => _steps = v.round()),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text('1 000', style: TextStyle(fontSize: 11)),
                      Text('10 000', style: TextStyle(fontSize: 11, color: Colors.green)),
                      Text('20 000', style: TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // --- Сон ---
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.bedtime_outlined, color: Colors.indigo),
                      const SizedBox(width: 8),
                      const Text('Часов сна',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text(
                        '${_sleepHours.toStringAsFixed(1)} ч',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Slider(
                    value: _sleepHours,
                    min: 4,
                    max: 12,
                    divisions: 16,
                    label: '${_sleepHours.toStringAsFixed(1)} ч',
                    onChanged: (v) => setState(() => _sleepHours = v),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: const [
                      Text('4 ч', style: TextStyle(fontSize: 11)),
                      Text('8 ч', style: TextStyle(fontSize: 11, color: Colors.indigo)),
                      Text('12 ч', style: TextStyle(fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          FilledButton.icon(
            icon: const Icon(Icons.save),
            label: const Text('Сохранить цели'),
            onPressed: _save,
          ),

          const SizedBox(height: 32),

          // --- Достижения ---
          const Text(
            'Достижения',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...achievements.map((a) => _AchievementTile(achievement: a)),
        ],
      ),
    );
  }

  Future<void> _save() async {
    await ref.read(goalsProvider.notifier).save(
          UserGoals(dailySteps: _steps, sleepHours: _sleepHours),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Цели сохранены')),
      );
    }
  }
}

class _AchievementTile extends StatelessWidget {
  final Achievement achievement;
  const _AchievementTile({required this.achievement});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Text(
        achievement.icon,
        style: TextStyle(
          fontSize: 28,
          color: achievement.isUnlocked ? null : const Color(0xFF000000),
        ),
      ),
      title: Text(
        achievement.title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: achievement.isUnlocked ? null : Colors.grey,
        ),
      ),
      subtitle: Text(achievement.description),
      trailing: achievement.isUnlocked
          ? const Icon(Icons.check_circle, color: Colors.green)
          : const Icon(Icons.lock_outline, color: Colors.grey),
    );
  }
}
