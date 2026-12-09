import 'package:flutter/material.dart';

enum MilestoneStatus { claimed, claimable, pending, inProgress }
class Milestone {
  const Milestone({
    required this.id,
    this.slug = '',
    required this.title,
    this.description = '',
    required this.targetValue,
    required this.currentValue,
    this.isUnlocked = false,
    this.isClaimed = false,
    this.badgeIcon,
    this.xpReward = 0,
  });

  final int id;
  // The Django API claims milestones by slug
  final String slug;
  final String title;
  final String description;
  final int targetValue;
  final int currentValue;
  final bool isUnlocked;
  final bool isClaimed;
  final String? badgeIcon;
  final int xpReward;

  double get progress =>
      targetValue > 0 ? (currentValue / targetValue).clamp(0.0, 1.0) : 0.0;

  bool get canClaim => isUnlocked && !isClaimed;
  String get plant => 'All';

  factory Milestone.fromJson(Map<String, dynamic> json) {
    // The Django API sends a card: {milestone: {...}, percent, claimed, pending, ready}
    if (json['milestone'] is Map) {
      final m = Map<String, dynamic>.from(json['milestone'] as Map);
      final target = (m['target'] as num?)?.toInt() ?? 1;
      final percent = (json['percent'] as num?)?.toInt() ?? 0;
      final claimed = json['claimed'] == true;
      final pending = json['pending'] == true;
      final slug = m['slug']?.toString() ?? '';
      return Milestone(
        id: slug.hashCode,
        slug: slug,
        title: m['title']?.toString() ?? '',
        description: m['description']?.toString() ?? '',
        targetValue: target,
        currentValue: (target * percent / 100).round(),
        isUnlocked: json['ready'] == true || claimed,
        // A pending claim is waiting for an admin, so it can't be claimed again
        isClaimed: claimed || pending,
        badgeIcon: m['metric']?.toString(),
      );
    }
    return Milestone(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      targetValue: (json['target_value'] as num?)?.toInt() ?? 1,
      currentValue: (json['current_value'] as num?)?.toInt() ?? 0,
      isUnlocked: json['is_unlocked'] as bool? ?? false,
      isClaimed: json['is_claimed'] as bool? ?? false,
      badgeIcon: json['badge_icon'] as String?,
      xpReward: (json['xp_reward'] as num?)?.toInt() ?? 0,
    );
  }

  MilestoneStatus get status {
    if (isClaimed) return MilestoneStatus.claimed;
    if (canClaim) return MilestoneStatus.claimable;
    return MilestoneStatus.inProgress;
  }

  IconData get icon => switch (badgeIcon) {
        'harvest' => Icons.agriculture_outlined,
        'streak' => Icons.calendar_today_outlined,
        'community' => Icons.groups_outlined,
        'collector' => Icons.local_florist_outlined,
        _ => Icons.workspace_premium_outlined,
      };

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'target_value': targetValue,
      'current_value': currentValue,
      'is_unlocked': isUnlocked,
      'is_claimed': isClaimed,
      'badge_icon': badgeIcon,
      'xp_reward': xpReward,
    };
  }
}
