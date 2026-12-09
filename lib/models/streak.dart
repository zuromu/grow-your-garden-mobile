class Streak {
  const Streak({
    required this.currentStreak,
    required this.longestStreak,
    this.lastActivityDate,
    this.isActiveToday = false,
  });

  final int currentStreak;
  final int longestStreak;
  final DateTime? lastActivityDate;
  final bool isActiveToday;

  List<bool> get week {
    final todayIdx = DateTime.now().weekday - 1; // 0 = Senin .. 6 = Minggu
    return List.generate(7, (i) {
      if (i > todayIdx) return false;
      final daysAgo = todayIdx - i;
      if (daysAgo == 0) return isActiveToday;
      final activePastDays = isActiveToday ? currentStreak - 1 : currentStreak;
      return daysAgo <= activePastDays;
    });
  }
  
  factory Streak.fromJson(Map<String, dynamic> json) {
    return Streak(
      currentStreak: (json['current_streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      lastActivityDate: json['last_activity_date'] != null
          ? DateTime.tryParse(json['last_activity_date'] as String)
          : null,
      isActiveToday: json['is_active_today'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'current_streak': currentStreak,
      'longest_streak': longestStreak,
      if (lastActivityDate != null)
        'last_activity_date': lastActivityDate!.toIso8601String(),
      'is_active_today': isActiveToday,
    };
  }
}