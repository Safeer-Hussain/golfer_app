import 'package:flutter/material.dart';

import '../../../domain/entities/stableford_quota_entity.dart';

class QuotaLeaderboardCard extends StatelessWidget {
  final List<PlayerQuotaStanding> standings;
  final double stakePerPoint;

  const QuotaLeaderboardCard({
    super.key,
    required this.standings,
    required this.stakePerPoint,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.leaderboard_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Flight Quota Standings & Pace',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '\$${stakePerPoint.toStringAsFixed(0)}/pt',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (standings.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No players active in flight.',
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            ...standings.asMap().entries.map((entry) {
              final rank = entry.key + 1;
              final s = entry.value;
              final progress = s.targetQuota > 0
                  ? (s.totalPoints / s.targetQuota).clamp(0.0, 1.0)
                  : 1.0;

              final paceBg = s.hasClearedQuota
                  ? colorScheme.primaryContainer
                  : (s.isAheadOfPace
                        ? colorScheme.tertiaryContainer
                        : colorScheme.errorContainer);
              final paceFg = s.hasClearedQuota
                  ? colorScheme.onPrimaryContainer
                  : (s.isAheadOfPace
                        ? colorScheme.onTertiaryContainer
                        : colorScheme.onErrorContainer);

              final netColor = s.netPurseBalance > 0.01
                  ? colorScheme.primary
                  : (s.netPurseBalance < -0.01
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant);

              final netPrefix = s.netPurseBalance > 0.01 ? '+' : '';

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: rank == 1
                      ? colorScheme.primary.withValues(alpha: 0.08)
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: rank == 1
                        ? colorScheme.primary.withValues(alpha: 0.35)
                        : colorScheme.outlineVariant,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: rank == 1
                                ? colorScheme.primary
                                : colorScheme.surfaceContainerLow,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '$rank',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: rank == 1
                                  ? colorScheme.onPrimary
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.playerName,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Idx ${s.handicapIndex.toStringAsFixed(1)}  |  Quota ${s.targetQuota} pts',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: paceBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${s.formattedPaceDelta} Pace',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: paceFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        backgroundColor: colorScheme.surfaceContainerLow,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          s.hasClearedQuota
                              ? colorScheme.primary
                              : colorScheme.secondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Pts: ${s.totalPoints}/${s.targetQuota}  (Overall ${s.formattedQuotaDeficit})',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${s.statusLabel}  $netPrefix\$${s.netPurseBalance.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: netColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
