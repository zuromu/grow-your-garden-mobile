import 'package:flutter/material.dart';
import '../../models/milestone.dart';

class MilestoneTile extends StatelessWidget {
  const MilestoneTile({
    super.key,
    required this.milestone,
    this.onClaim,
    this.isBusy = false,
  });

  final Milestone milestone;
  final VoidCallback? onClaim;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: milestone.isUnlocked
                  ? colors.primaryContainer
                  : colors.surfaceContainerHighest,
              child: Icon(
                milestone.isUnlocked
                    ? Icons.emoji_events_rounded
                    : Icons.lock_outline_rounded,
                color: milestone.isUnlocked
                    ? colors.primary
                    : colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    milestone.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (milestone.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      milestone.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: milestone.progress,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${milestone.currentValue}/${milestone.targetValue} • +${milestone.xpReward} XP',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (milestone.isClaimed)
              Icon(Icons.verified_rounded, color: colors.primary)
            else if (milestone.canClaim)
              FilledButton(
                onPressed: isBusy ? null : onClaim,
                child: const Text('Claim'),
              ),
          ],
        ),
      ),
    );
  }
}