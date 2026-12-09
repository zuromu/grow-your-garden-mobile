import 'package:grow_your_garden_mobile/screens/goal_form_screen.dart';

class Goal {
  const Goal({
    required this.id,
    required this.title,
    this.description = '',
    required this.targetValue,
    required this.currentValue,
    this.unit = '',
    this.deadline,
    this.isCompleted = false,
    this.isClaimed = false,
    this.xpReward = 0,
  });

  final int id;
  final String title;
  final String description;
  final int targetValue;
  final int currentValue;
  final String unit;
  final DateTime? deadline;
  final bool isCompleted;
  final bool isClaimed;
  final int xpReward;

  int get done => currentValue;
  int get total => targetValue;
  String get plant => unit.isNotEmpty ? unit : 'All';
  String get subtitle =>
      '${unit.isNotEmpty ? unit : 'General'} · ${deadline == null ? 'no deadline' : 'by ${fmtShort(deadline!)}'}';
  double get progress =>
      targetValue > 0 ? (currentValue / targetValue).clamp(0.0, 1.0) : 0.0;

  bool get canClaim => (isCompleted || currentValue >= targetValue) && !isClaimed;

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      // The Django API names: reason, target, done, finish_by, is_complete
      description: (json['description'] ?? json['reason']) as String? ?? '',
      targetValue: ((json['target_value'] ?? json['target']) as num?)?.toInt() ?? 1,
      currentValue: ((json['current_value'] ?? json['done']) as num?)?.toInt() ?? 0,
      unit: (json['unit'] ?? json['plant_name']) as String? ?? '',
      deadline: (json['deadline'] ?? json['finish_by']) != null
          ? DateTime.tryParse((json['deadline'] ?? json['finish_by']) as String)
          : null,
      isCompleted: (json['is_completed'] ?? json['is_complete']) as bool? ?? false,
      isClaimed: json['is_claimed'] as bool? ?? false,
      xpReward: (json['xp_reward'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'target_value': targetValue,
      if (unit.isNotEmpty) 'unit': unit,
      if (deadline != null) 'deadline': deadline!.toIso8601String(),
    };
  }
}