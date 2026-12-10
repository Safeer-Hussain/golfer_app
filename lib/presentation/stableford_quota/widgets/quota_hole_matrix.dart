import 'package:flutter/material.dart';

import '../../../data/models/player_model.dart';
import '../../../domain/entities/stableford_quota_entity.dart';

class QuotaHoleMatrix extends StatelessWidget {
  final List<HoleQuotaScore> holeResults;
  final List<PlayerModel> players;
  final StablefordPointScale pointScale;
  final void Function(String playerId, int holeIndex, int strokes)?
  onScoreChanged;

  const QuotaHoleMatrix({
    super.key,
    required this.holeResults,
    required this.players,
    required this.pointScale,
    this.onScoreChanged,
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
                Icons.grid_view_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hole-by-Hole Quota Pace Ledger',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                pointScale.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: holeResults.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              return _buildHoleCard(context, index, holeResults[index]);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHoleCard(
    BuildContext context,
    int holeIndex,
    HoleQuotaScore hole,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: hole.isPending
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Hole ${hole.holeNumber}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Par ${hole.par}  |  SI ${hole.strokeIndex}',
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: hole.isPending
                      ? colorScheme.surfaceContainer
                      : colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  hole.isPending ? 'Upcoming' : 'Scored',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: hole.isPending
                        ? colorScheme.onSurfaceVariant
                        : colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: players.map((player) {
                final gross = hole.playerGrossScores[player.id] ?? 0;
                final pts = hole.playerPointsEarned[player.id] ?? 0;
                final cumPts = hole.playerCumulativePoints[player.id] ?? 0;
                final pace = hole.playerPaceDeltaAtHole[player.id] ?? 0.0;
                final paceSign = pace > 0.05 ? '+' : '';
                final paceText = pace.abs() < 0.05
                    ? 'E'
                    : '$paceSign${pace.toStringAsFixed(1)}';

                final chipBg = gross <= 0
                    ? colorScheme.surface
                    : (pts >= 3
                          ? colorScheme.primaryContainer
                          : (pts == 0
                                ? colorScheme.errorContainer
                                : colorScheme.surface));

                return Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: chipBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        player.name.split(' ').first,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (onScoreChanged != null)
                            InkWell(
                              onTap: () {
                                final next = gross <= 0 ? hole.par : gross - 1;
                                if (next >= 1) {
                                  onScoreChanged!(player.id, holeIndex, next);
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: Icon(
                                  Icons.remove_rounded,
                                  size: 14,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          Text(
                            gross > 0 ? '$gross ($pts pt)' : '-',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          if (onScoreChanged != null)
                            InkWell(
                              onTap: () {
                                final next = gross <= 0 ? hole.par : gross + 1;
                                if (next <= 15) {
                                  onScoreChanged!(player.id, holeIndex, next);
                                }
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: Icon(
                                  Icons.add_rounded,
                                  size: 14,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        gross > 0 ? 'Tot $cumPts ($paceText)' : 'Pending',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: pace >= 0
                              ? colorScheme.primary
                              : colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
