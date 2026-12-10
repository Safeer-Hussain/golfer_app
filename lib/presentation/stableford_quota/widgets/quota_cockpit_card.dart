import 'package:flutter/material.dart';

import '../../../domain/entities/stableford_quota_entity.dart';

class QuotaCockpitCard extends StatelessWidget {
  final StablefordQuotaResult result;
  final int throughHole;
  final ValueChanged<StablefordPointScale> onPointScaleChanged;
  final ValueChanged<QuotaCalculationBasis> onBasisChanged;
  final ValueChanged<double> onStakeChanged;
  final ValueChanged<int> onThroughHoleChanged;

  const QuotaCockpitCard({
    super.key,
    required this.result,
    required this.throughHole,
    required this.onPointScaleChanged,
    required this.onBasisChanged,
    required this.onStakeChanged,
    required this.onThroughHoleChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final leader = result.leader;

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
          // Title Header + Round Progress Badge
          Row(
            children: [
              Icon(
                Icons.analytics_rounded,
                size: 20,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Stableford Quota Cockpit',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'Thru $throughHole / 18 H',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Leader Pace Highlight Row
          if (leader != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: colorScheme.primaryContainer,
                    child: Icon(
                      Icons.emoji_events_rounded,
                      size: 18,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pace Leader: ${leader.playerName}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${leader.totalPoints} / ${leader.targetQuota} pts  |  Need ${leader.pointsRemainingToQuota <= 0 ? 0 : leader.pointsRemainingToQuota} more',
                          style: TextStyle(
                            fontSize: 11,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: leader.isAheadOfPace
                          ? colorScheme.primaryContainer
                          : colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${leader.formattedPaceDelta} Pace',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: leader.isAheadOfPace
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),

          // Round Stage / Through Hole Quick Chips
          Text(
            'Live Round Cut-Off Hole',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final stage in [6, 9, 12, 15, 18])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              stage == 18 ? 'Final 18H' : 'Thru $stage',
                              style: const TextStyle(fontSize: 11),
                            ),
                            selected: throughHole == stage,
                            onSelected: (_) => onThroughHoleChanged(stage),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Previous Cut-Off Hole',
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
                onPressed: throughHole > 1
                    ? () => onThroughHoleChanged(throughHole - 1)
                    : null,
              ),
              IconButton(
                tooltip: 'Next Cut-Off Hole',
                icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                onPressed: throughHole < 18
                    ? () => onThroughHoleChanged(throughHole + 1)
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Point Scale Selector
          Text(
            'Scoring Scale',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<StablefordPointScale>(
              segments: const [
                ButtonSegment(
                  value: StablefordPointScale.standard,
                  label: Text('Standard (1-5)', style: TextStyle(fontSize: 11)),
                ),
                ButtonSegment(
                  value: StablefordPointScale.chicagoBonus,
                  label: Text('Chicago Bonus', style: TextStyle(fontSize: 11)),
                ),
              ],
              selected: {result.pointScale},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) {
                  onPointScaleChanged(set.first);
                }
              },
            ),
          ),
          const SizedBox(height: 10),

          // Quota Calculation Basis & Stake Selector
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '36 Minus Basis',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SegmentedButton<QuotaCalculationBasis>(
                      segments: const [
                        ButtonSegment(
                          value: QuotaCalculationBasis.handicapIndex,
                          label: Text('Index', style: TextStyle(fontSize: 11)),
                        ),
                        ButtonSegment(
                          value: QuotaCalculationBasis.courseHandicap,
                          label: Text('Course', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                      selected: {result.basis},
                      onSelectionChanged: (set) {
                        if (set.isNotEmpty) {
                          onBasisChanged(set.first);
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stake (\$/Pt)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [1.0, 2.0, 5.0].map((val) {
                          final isSelected =
                              (result.stakePerPoint - val).abs() < 0.01;
                          return Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: ChoiceChip(
                              label: Text(
                                '\$${val.toStringAsFixed(0)}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              selected: isSelected,
                              onSelected: (_) => onStakeChanged(val),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
