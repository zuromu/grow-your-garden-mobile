import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/goal.dart';
import '../models/milestone.dart';
import '../models/streak.dart';
import '../providers/auth_provider.dart';
import '../services/achievements_service.dart';
import '../services/event_service.dart' show ApiException;
import '../theme/app_theme.dart';
import 'achievements_widgets.dart';
import 'celebration_screen.dart';
import 'goal_form_screen.dart';

enum LoadState { loading, error, data }

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});
  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  AchievementsService get _service =>
      AchievementsService(token: context.read<AuthProvider>().token);

  LoadState state = LoadState.loading;
  String? loadErrorMessage;
  String filter = 'All';
  // Names exactly as the server's plant list has them (the goal is saved with that plant)
  final plants = const ['All', 'Tomato', 'Sweet basil', 'Lettuce'];

  Streak streak = const Streak(currentStreak: 0, longestStreak: 0);
  List<Goal> goals = [];
  List<Milestone> milestones = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      state = LoadState.loading;
      loadErrorMessage = null;
    });
    try {
      final overview = await _service.getOverview();
      if (!mounted) return;
      setState(() {
        streak = overview.streak;
        goals = overview.goals;
        milestones = overview.milestones;
        state = LoadState.data;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        state = LoadState.error;
        loadErrorMessage = error.message;
      });
    }
  }

  void toast(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.inverse,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Text(msg, style: AppText.body.copyWith(color: Colors.white)),
    ));

  Future<void> _newGoal() async {
    final d = await Navigator.push<GoalDraft>(
      context,
      MaterialPageRoute(
        builder: (_) => GoalFormScreen(
          plants: plants.skip(1).toList(),
          onSubmit: (draft) async {
            try {
              await _service.createGoal(
                title: draft.name,
                description: draft.why,
                targetValue: draft.target,
                unit: draft.plant,
                deadline: draft.deadline,
              );
            } on ApiException catch (e) {
              toast(e.message);
              rethrow;
            }
          },
        ),
      ),
    );
    if (d != null) {
      await _loadData();
      toast('Goal started. Log progress whenever you can.');
    }
  }

  Future<void> _editGoal(Goal g) async {
    final d = await Navigator.push<GoalDraft>(
      context,
      MaterialPageRoute(
        builder: (_) => GoalFormScreen(
          plants: plants.skip(1).toList(),
          loggedCount: g.done,
          initial: GoalDraft(
            name: g.title,
            plant: plants.contains(g.plant) ? g.plant : plants[1],
            target: g.total,
            deadline: g.deadline,
            why: g.description,
          ),
          onSubmit: (draft) async {
            try {
              await _service.updateGoal(
                g.id,
                title: draft.name,
                description: draft.why,
                targetValue: draft.target,
                unit: draft.plant,
                deadline: draft.deadline,
              );
            } on ApiException catch (e) {
              toast(e.message);
              rethrow;
            }
          },
        ),
      ),
    );
    if (d != null) {
      await _loadData();
      toast('Changes saved.');
    }
  }

  Future<void> _deleteGoal(Goal g) async {
    final ok = await showDeleteGoalDialog(context, g.title);
    if (ok != true) return;
    try {
      await _service.deleteGoal(g.id);
      await _loadData();
      toast("Goal deleted. It's off your list now.");
    } on ApiException catch (e) {
      toast(e.message);
    }
  }

  Future<void> _logProgress(Goal g) async {
    final n = await showLogProgressSheet(context, g);
    if (n == null) return;
    try {
      final updated = await _service.logGoalProgress(g.id, increment: n);
      await _loadData();
      if (!mounted) return;
      if (updated.isCompleted || updated.currentValue >= updated.targetValue) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CelebrationScreen.goalComplete(title: g.title),
          ),
        );
      } else {
        toast('Progress saved. Keep going!');
      }
    } on ApiException catch (e) {
      toast(e.message);
    }
  }

  Future<void> _claimMilestone(Milestone m) async {
    try {
      await _service.claimMilestone(m.slug);
      await _loadData();
      toast('Claim sent. A moderator will approve ${m.title} soon.');
    } on ApiException catch (e) {
      toast(e.message);
    }
  }

  void showBadgeUnlocked(Milestone m) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CelebrationScreen.badgeUnlocked(
            badgeName: m.title,
            message: m.description,
            icon: m.icon,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(children: [
                RoundIconButton(Icons.arrow_back_ios_new_rounded,
                    onTap: () => Navigator.maybePop(context)),
                const SizedBox(width: 12),
                Text('Achievements', style: AppText.title),
              ]),
            ),
            Expanded(
              child: switch (state) {
                LoadState.loading => _skeleton(),
                LoadState.error => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: StateMessage(
                        icon: Icons.cloud_off_outlined,
                        title: "Couldn't load your achievements",
                        message: loadErrorMessage ?? 'Could not load achievements.',
                        actionLabel: 'Try again',
                        onAction: _loadData,
                      ),
                    ),
                  ),
                LoadState.data => _content(),
              },
            ),
          ]),
        ),
      );

  Widget _skeleton() =>
      ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 48), children: const [
        SkeletonBox(height: 120),
        SizedBox(height: 16),
        SkeletonBox(height: 120),
        SizedBox(height: 16),
        SkeletonBox(width: 140, height: 22, radius: 8),
        SizedBox(height: 16),
        SkeletonBox(height: 110),
        SizedBox(height: 16),
        SkeletonBox(height: 110),
      ]);

  Widget _content() {
    final shown = milestones
        .where((m) => filter == 'All' || m.plant == filter || m.plant == 'All')
        .toList();
    final badgesDone =
        milestones.where((m) => m.status == MilestoneStatus.claimed).length;
    final badgesTotal = milestones.isEmpty ? 12 : milestones.length;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 48), children: [
        StreakCard(streak: streak.currentStreak, week: streak.week),
        const SizedBox(height: 16),
        BadgeSummaryCard(done: badgesDone, total: badgesTotal),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text('My goals', style: AppText.heading)),
          SmallPill('New goal', Icons.add, vPad: 10, onTap: _newGoal),
        ]),
        const SizedBox(height: 16),
        if (goals.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(20),
            child: StateMessage(
              title: 'No goals yet',
              message:
                  "Start a goal for a plant you're growing to track your progress.",
              actionLabel: 'Start a goal',
              actionKind: BtnKind.soft,
              onAction: _newGoal,
            ),
          )
        else
          for (final g in goals) ...[
            GoalCard(
              goal: g,
              onMenu: () => showGoalOptionsSheet(
                context,
                title: g.title,
                onEdit: () => _editGoal(g),
                onDelete: () => _deleteGoal(g),
              ),
              onLog: () => _logProgress(g),
            ),
            const SizedBox(height: 16),
          ],
        Text('Milestones', style: AppText.heading),
        const SizedBox(height: 16),
        Text(
          'Plants count when you post them in Garden or save them in Plants. Harvests count when you log progress.',
          style: AppText.caption,
        ),
        const SizedBox(height: 16),
        PlantFilterChips(
            items: plants,
            selected: filter,
            onSelected: (v) => setState(() => filter = v)),
        const SizedBox(height: 16),
        if (shown.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: StateMessage(
              title: 'No milestones for this plant yet',
              message: 'Try another plant, or check back later.',
            ),
          )
        else
          for (final m in shown) ...[
            MilestoneTile(
              m,
              onTap: () => showBadgeSheet(context, m,
                  onClaim: () => _claimMilestone(m)),
              onClaim: () => _claimMilestone(m),
            ),
            const SizedBox(height: 16),
          ],
      ]),
    );
  }
}
