// lib/features/achievements/achievements_widgets.dart
import 'package:flutter/material.dart';
import '../models/goal.dart';
import '../models/milestone.dart';
import '../theme/app_theme.dart';

// ───────────────────────── Primitives ─────────────────────────
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: child,
      );
}

class AppProgressBar extends StatelessWidget {
  final double value;
  const AppProgressBar(this.value, {super.key});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: LinearProgressIndicator(
          value: value,
          minHeight: 8,
          backgroundColor: AppColors.brandTint,
          valueColor: const AlwaysStoppedAnimation(AppColors.brandStrong),
        ),
      );
}

class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color bg, fg;
  const RoundIconButton(this.icon, {super.key, this.onTap,
      this.bg = AppColors.surface, this.fg = AppColors.textPrimary});
  @override
  Widget build(BuildContext context) => Material(
        color: bg,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(width: 40, height: 40, child: Icon(icon, size: 24, color: fg)),
        ),
      );
}

/// Pill kecil (New goal, Log progress)
class SmallPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final double vPad;
  const SmallPill(this.label, this.icon, {super.key, this.onTap, this.vPad = 8});
  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.brandSoft,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: vPad),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 20, color: AppColors.brandStrong),
              const SizedBox(width: 6),
              Text(label, style: AppText.label.copyWith(color: AppColors.brandStrong)),
            ]),
          ),
        ),
      );
}

enum BtnKind { strong, soft, outline, danger }

/// Tombol besar 52px (Claim, Save progress, Cancel, Delete, dll.)
class AppButton extends StatelessWidget {
  final String label;
  final BtnKind kind;
  final VoidCallback? onTap;
  final bool expand;
  const AppButton(this.label, {super.key, this.kind = BtnKind.strong, this.onTap, this.expand = true});
  @override
  Widget build(BuildContext context) {
    final (bg, fg, side) = switch (kind) {
      BtnKind.strong => (AppColors.brandStrong, Colors.white, BorderSide.none),
      BtnKind.soft => (AppColors.brandSoft, AppColors.brandStrong, BorderSide.none),
      BtnKind.outline => (AppColors.surface, AppColors.textPrimary,
          const BorderSide(color: AppColors.borderStrong, width: 1.5)),
      BtnKind.danger => (AppColors.pink, AppColors.textDanger, BorderSide.none),
    };
    return SizedBox(
      height: 52,
      width: expand ? double.infinity : null,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26), side: side),
        ),
        child: Text(label, style: AppText.button.copyWith(color: fg)),
      ),
    );
  }
}

class IconTile extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final double size;
  const IconTile(this.icon, {super.key, this.bg = AppColors.brandTint, this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size / 3)),
        child: Icon(icon, size: 24, color: AppColors.textPrimary),
      );
}

// ───────────────────────── Streak card ─────────────────────────
class StreakCard extends StatelessWidget {
  final int streak;
  final List<bool> week; // 7 item, Senin..Minggu
  const StreakCard({super.key, required this.streak, required this.week});
  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.butter, borderRadius: BorderRadius.circular(20)),
        child: Column(children: [
          Row(children: [
            Text('$streak', style: AppText.display),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('day streak', style: AppText.title),
                Text('Check in tomorrow to keep it going.', style: AppText.caption),
              ]),
            ),
            const Icon(Icons.wb_sunny_outlined, size: 24, color: AppColors.textPrimary),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Column(children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                        color: week[i] ? AppColors.brandStrong : AppColors.surface,
                        shape: BoxShape.circle),
                    child: week[i] ? const Icon(Icons.check, size: 17, color: Colors.white) : null,
                  ),
                  const SizedBox(height: 4),
                  Text(_days[i], style: AppText.caption),
                ]),
              ),
            ],
          ]),
        ]),
      );
}

// ───────────────────────── Badge summary ─────────────────────────
class BadgeSummaryCard extends StatelessWidget {
  final int done, total;
  const BadgeSummaryCard({super.key, required this.done, required this.total});
  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(children: [
          SizedBox(
            width: 88,
            height: 88,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: total == 0 ? 0 : done / total,
                  strokeWidth: 8,
                  backgroundColor: AppColors.brandTint,
                  valueColor: const AlwaysStoppedAnimation(AppColors.brandStrong),
                ),
              ),
              Text('$done/$total', style: AppText.heading),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$done of $total badges', style: AppText.title),
              const SizedBox(height: 4),
              Text('${total - done} more to unlock. Badges come from real things you do, like posting or hosting.',
                  style: AppText.caption),
            ]),
          ),
        ]),
      );
}

// ───────────────────────── Goal card ─────────────────────────
class GoalCard extends StatelessWidget {
  final Goal goal;
  final VoidCallback onMenu, onLog;
  const GoalCard({super.key, required this.goal, required this.onMenu, required this.onLog});
  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(children: [
          Row(children: [
            const IconTile(Icons.eco_outlined),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(goal.title, style: AppText.title),
                Text(goal.subtitle, style: AppText.caption),
              ]),
            ),
            RoundIconButton(Icons.more_horiz, onTap: onMenu),
          ]),
          const SizedBox(height: 10),
          AppProgressBar(goal.progress),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Text('${goal.done} of ${goal.total} done',
                  style: AppText.label.copyWith(color: AppColors.textSecondary)),
            ),
            SmallPill('Log progress', Icons.add, onTap: onLog),
          ]),
        ]),
      );
}

// ───────────────────────── Milestone tile ─────────────────────────
class MilestoneTile extends StatelessWidget {
  final Milestone m;
  final VoidCallback? onTap, onClaim;
  const MilestoneTile(this.m, {super.key, this.onTap, this.onClaim});

  @override
  Widget build(BuildContext context) {
    final locked = m.status == MilestoneStatus.inProgress;
    final tileBg = m.status == MilestoneStatus.claimable
        ? AppColors.pink
        : locked ? AppColors.bgPage : AppColors.brandTint;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          IconTile(m.icon, bg: tileBg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(m.title,
                  style: AppText.title.copyWith(color: locked ? AppColors.textSecondary : AppColors.textPrimary)),
              const SizedBox(height: 6),
              Text(m.description, style: AppText.caption),
              const SizedBox(height: 6),
              AppProgressBar(m.progress),
            ]),
          ),
          const SizedBox(width: 12),
          _trailing(),
        ]),
      ),
    );
  }

  Widget _trailing() => switch (m.status) {
        MilestoneStatus.claimed => _chip('Claimed', AppColors.brandStrong, Colors.white, icon: Icons.check),
        MilestoneStatus.pending => _chip('Pending', AppColors.butter, AppColors.textPrimary),
        MilestoneStatus.claimable => AppButton('Claim', expand: false, onTap: onClaim),
        MilestoneStatus.inProgress => Text('${(m.progress * 100).round()}%',
            style: AppText.label.copyWith(color: AppColors.textSecondary)),
      };

  Widget _chip(String t, Color bg, Color fg, {IconData? icon}) => Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: icon != null ? 6 : 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 4)],
          Text(t, style: AppText.caption.copyWith(color: fg)),
        ]),
      );
}

// ───────────────────────── Filter chips ─────────────────────────
class PlantFilterChips extends StatelessWidget {
  final List<String> items;
  final String selected;
  final ValueChanged<String> onSelected;
  const PlantFilterChips({super.key, required this.items, required this.selected, required this.onSelected});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (final it in items) ...[
            GestureDetector(
              onTap: () => onSelected(it),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: it == selected ? AppColors.brandStrong : AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: it == selected ? null : Border.all(color: AppColors.borderSubtle),
                ),
                child: Text(it,
                    style: AppText.label.copyWith(color: it == selected ? Colors.white : AppColors.textPrimary)),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ]),
      );
}

// ───────────────────────── Empty / error / skeleton ─────────────────────────
class StateMessage extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final BtnKind actionKind;
  const StateMessage({super.key, this.icon, required this.title, this.message,
      this.actionLabel, this.onAction, this.actionKind = BtnKind.strong});
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Container(
            width: 80, height: 80,
            decoration: const BoxDecoration(color: AppColors.butter, shape: BoxShape.circle),
            child: Icon(icon, size: 36, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
        ],
        Text(title, textAlign: TextAlign.center,
            style: icon != null ? AppText.heading : AppText.title),
        if (message != null) ...[
          const SizedBox(height: 10),
          Text(message!, textAlign: TextAlign.center, style: AppText.body),
        ],
        if (actionLabel != null) ...[
          const SizedBox(height: 12),
          AppButton(actionLabel!, kind: actionKind, expand: false, onTap: onAction),
        ],
      ]);
}

class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const SkeletonBox({super.key, this.width, required this.height, this.radius = 20});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: 0.55,
        child: Container(
          width: width ?? double.infinity,
          height: height,
          decoration: BoxDecoration(color: AppColors.borderSubtle, borderRadius: BorderRadius.circular(radius)),
        ),
      );
}

Future<T?> _showAchievementSheet<T>(BuildContext context, Widget Function(BuildContext) content) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.scrim,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: content(sheetContext),
      ),
    );

Future<void> showBadgeSheet(BuildContext context, Milestone milestone, {VoidCallback? onClaim}) =>
    _showAchievementSheet<void>(
      context,
      (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(milestone.title, style: AppText.heading),
          const SizedBox(height: 12),
          Icon(milestone.icon, size: 52, color: AppColors.brandStrong),
          const SizedBox(height: 12),
          Text(milestone.description, style: AppText.body, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          AppProgressBar(milestone.progress),
          const SizedBox(height: 16),
          if (milestone.status == MilestoneStatus.claimable)
            AppButton(
              'Claim badge',
              onTap: () {
                Navigator.pop(sheetContext);
                onClaim?.call();
              },
            )
          else
            AppButton('Close', kind: BtnKind.outline, onTap: () => Navigator.pop(sheetContext)),
        ],
      ),
    );

Future<void> showGoalOptionsSheet(
  BuildContext context, {
  required String title,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
}) =>
    _showAchievementSheet<void>(
      context,
      (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: AppText.heading),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Edit goal'),
            onTap: () {
              Navigator.pop(sheetContext);
              onEdit();
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.textDanger),
            title: Text('Delete goal', style: TextStyle(color: AppColors.textDanger)),
            onTap: () {
              Navigator.pop(sheetContext);
              onDelete();
            },
          ),
        ],
      ),
    );

Future<bool?> showDeleteGoalDialog(BuildContext context, String title) => showDialog<bool>(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Delete "$title"?', style: AppText.heading),
        content: const Text('Your progress on this goal will also be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text('Delete', style: TextStyle(color: AppColors.textDanger)),
          ),
        ],
      ),
    );

Future<int?> showLogProgressSheet(BuildContext context, Goal goal) {
  var count = 1;
  return _showAchievementSheet<int>(
    context,
    (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Log progress', style: AppText.heading),
          const SizedBox(height: 8),
          Text('${goal.title} · ${goal.done} of ${goal.total} done', style: AppText.body),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RoundIconButton(
                Icons.remove,
                onTap: () => setSheetState(() => count = (count - 1).clamp(1, 999).toInt()),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text('$count', style: AppText.display),
              ),
              RoundIconButton(Icons.add, onTap: () => setSheetState(() => count++)),
            ],
          ),
          const SizedBox(height: 16),
          AppButton('Save progress', onTap: () => Navigator.pop(sheetContext, count)),
        ],
      ),
    ),
  );
}
