class Achievement {
  final String id;
  final String title;
  final String description;
  final String icon;
  final bool isUnlocked;
  final DateTime? unlockedAt;

  const Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.isUnlocked,
    this.unlockedAt,
  });

  Achievement copyWith({bool? isUnlocked, DateTime? unlockedAt}) {
    return Achievement(
      id: id,
      title: title,
      description: description,
      icon: icon,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      unlockedAt: unlockedAt ?? this.unlockedAt,
    );
  }

  /// Предопределённые достижения
  static List<Achievement> get defaults => [
        const Achievement(
          id: 'streak_7',
          title: '7 дней подряд',
          description: 'Вставай вовремя 7 дней подряд',
          icon: '🔥',
          isUnlocked: false,
        ),
        const Achievement(
          id: 'streak_30',
          title: 'Месяц дисциплины',
          description: '30 дней подряд без игнора',
          icon: '🏆',
          isUnlocked: false,
        ),
        const Achievement(
          id: 'steps_10k',
          title: '10 000 шагов',
          description: 'Пройди 10 000 шагов за день',
          icon: '👟',
          isUnlocked: false,
        ),
        const Achievement(
          id: 'sleep_8h',
          title: 'Идеальный сон',
          description: 'Поспи ровно 8 часов',
          icon: '😴',
          isUnlocked: false,
        ),
        const Achievement(
          id: 'recovery_90',
          title: 'Пик формы',
          description: 'Достигни индекса восстановления 90+',
          icon: '⚡',
          isUnlocked: false,
        ),
        const Achievement(
          id: 'math_master',
          title: 'Математик',
          description: 'Реши 50 задач в режиме "Математика"',
          icon: '🧮',
          isUnlocked: false,
        ),
      ];
}
