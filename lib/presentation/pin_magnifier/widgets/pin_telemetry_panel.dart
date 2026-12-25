import 'package:flutter/material.dart';

import '../../../core/utils/yardage_formatter.dart';
import '../../../domain/entities/pin_magnifier_entity.dart';

class PinTelemetryPanel extends StatelessWidget {
  final PinMagnifierMeasurement measurement;
  final String unitSystem;
  final int lockConfirmationCount;
  final ValueChanged<PinTargetZone> onSelectZone;

  const PinTelemetryPanel({
    super.key,
    required this.measurement,
    required this.unitSystem,
    required this.lockConfirmationCount,
    required this.onSelectZone,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final unit = YardageFormatter.unitLabel(unitSystem);

    final effectiveStr = YardageFormatter.formatNumber(
      measurement.effectiveDistanceYards,
      unitSystem,
    );
    final rawStr = YardageFormatter.formatNumber(
      measurement.rawDistanceYards,
      unitSystem,
    );
    final frontStr = YardageFormatter.formatNumber(
      measurement.frontDistanceYards,
      unitSystem,
    );
    final backStr = YardageFormatter.formatNumber(
      measurement.backDistanceYards,
      unitSystem,
    );

    final adjTotal = measurement.totalAdjustmentYards;
    final adjSign = adjTotal > 0 ? '+' : '';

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
                Icons.center_focus_strong_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Hole ${measurement.holeNumber} Pin Lock Telemetry',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: measurement.isLocked
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.vibration_rounded,
                      size: 12,
                      color: measurement.isLocked
                          ? colorScheme.onPrimaryContainer
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Locks: $lockConfirmationCount',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: measurement.isLocked
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Main Distance Readout Banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        measurement.slopeEnabled
                            ? 'PLAYS LIKE (${measurement.targetZone.label.toUpperCase()})'
                            : 'RAW LASER (${measurement.targetZone.label.toUpperCase()})',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.6,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$effectiveStr $unit',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: colorScheme.primary,
                        ),
                      ),
                      Text(
                        measurement.slopeEnabled
                            ? 'Raw $rawStr $unit  |  Delta $adjSign$adjTotal y (Elev ${measurement.elevationFeet >= 0 ? "+${measurement.elevationFeet}" : measurement.elevationFeet} ft)'
                            : 'Slope disabled for tournament legal play',
                        style: TextStyle(
                          fontSize: 10,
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
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'CLUB',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        measurement.recommendedClubName,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          // Tappable Front / Center / Back Quick Snap Pills
          Row(
            children: [
              Expanded(
                child: _ZoneSnapButton(
                  label: 'Front',
                  value: '$frontStr $unit',
                  isSelected: measurement.targetZone == PinTargetZone.front,
                  onTap: () => onSelectZone(PinTargetZone.front),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _ZoneSnapButton(
                  label: 'Center',
                  value: '$rawStr $unit',
                  isSelected: measurement.targetZone == PinTargetZone.center,
                  onTap: () => onSelectZone(PinTargetZone.center),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _ZoneSnapButton(
                  label: 'Back',
                  value: '$backStr $unit',
                  isSelected: measurement.targetZone == PinTargetZone.back,
                  onTap: () => onSelectZone(PinTargetZone.back),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Confidence Meter
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pin Seeker Confidence',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${measurement.confidencePercent}%  |  ${measurement.distanceToPinMeters.toStringAsFixed(1)}m off pin',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (measurement.confidencePercent / 100.0).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: colorScheme.surfaceContainerLow,
              valueColor: AlwaysStoppedAnimation<Color>(
                measurement.isLocked
                    ? colorScheme.primary
                    : colorScheme.tertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneSnapButton extends StatelessWidget {
  final String label;
  final String value;
  final bool isSelected;
  final VoidCallback onTap;

  const _ZoneSnapButton({
    required this.label,
    required this.value,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primaryContainer
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? colorScheme.primary
                : colorScheme.outlineVariant,
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: isSelected
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurface,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
