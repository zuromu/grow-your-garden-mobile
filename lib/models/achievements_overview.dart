import 'goal.dart';
import 'milestone.dart';
import 'streak.dart';


class AchievementsOverview {
  const AchievementsOverview({
    required this.goals,
    required this.milestones,
    required this.streak,
    this.totalXp = 0,
  });

  final List<Goal> goals;
  final List<Milestone> milestones;
  final Streak streak;
  final int totalXp;

  factory AchievementsOverview.fromJson(Map<String, dynamic> json) {
    final goalsList = (json['goals'] as List? ?? [])
        .map((e) => Goal.fromJson(e as Map<String, dynamic>))
        .toList();
    final milestonesList = (json['milestones'] as List? ?? [])
        .map((e) => Milestone.fromJson(e as Map<String, dynamic>))
        .toList();

    return AchievementsOverview(
      goals: goalsList,
      milestones: milestonesList,
      streak: json['streak'] != null
          ? Streak.fromJson(json['streak'] as Map<String, dynamic>)
          : const Streak(currentStreak: 0, longestStreak: 0),
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
    );
  }
}