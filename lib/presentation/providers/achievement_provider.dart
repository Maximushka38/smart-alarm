import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../domain/entities/achievement.dart';
import '../../data/models/achievement_model.dart';
import '../../core/constants/app_constants.dart';

class AchievementNotifier extends StateNotifier<List<Achievement>> {
  AchievementNotifier() : super(Achievement.defaults) {
    _load();
  }

  Box<AchievementModel> get _box =>
      Hive.box<AchievementModel>(AppConstants.achievementsBox);

  void _load() {
    final templates = Achievement.defaults;
    state = templates.map((t) {
      final saved = _box.get(t.id);
      return saved != null ? saved.toEntity(t) : t;
    }).toList();
  }

  Future<void> unlock(String id) async {
    final updated = state.map((a) {
      if (a.id == id && !a.isUnlocked) {
        final unlocked = a.copyWith(isUnlocked: true, unlockedAt: DateTime.now());
        _box.put(id, AchievementModel.fromEntity(unlocked));
        return unlocked;
      }
      return a;
    }).toList();
    state = updated;
  }

  /// Проверить все условия и разблокировать подходящие
  Future<void> checkConditions({
    required List<dynamic> summaries,
    required int mathSolved,
  }) async {
    for (final a in state) {
      if (a.isUnlocked) continue;
      switch (a.id) {
        case 'steps_10k':
          if (summaries.any((s) => (s.steps as int) >= 10000)) unlock(a.id);
          break;
        case 'sleep_8h':
          if (summaries.any((s) => (s.sleepMinutes as int) >= 480)) {
            unlock(a.id);
          }
          break;
        case 'recovery_90':
          if (summaries.any((s) => (s.recoveryIndex as int) >= 90)) {
            unlock(a.id);
          }
          break;
        case 'math_master':
          if (mathSolved >= 50) unlock(a.id);
          break;
      }
    }
  }
}

final achievementProvider =
    StateNotifierProvider<AchievementNotifier, List<Achievement>>(
  (ref) => AchievementNotifier(),
);
