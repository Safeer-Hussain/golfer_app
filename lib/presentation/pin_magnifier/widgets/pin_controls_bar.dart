import 'package:flutter/material.dart';

import '../../../domain/entities/pin_magnifier_entity.dart';

class PinControlsBar extends StatelessWidget {
  final MagnifierZoomLevel zoomLevel;
  final ReticleStyle reticleStyle;
  final bool slopeEnabled;
  final bool hapticsEnabled;
  final ValueChanged<MagnifierZoomLevel> onZoomChanged;
  final ValueChanged<ReticleStyle> onReticleChanged;
  final void Function(double northStep, double eastStep) onNudge;
  final VoidCallback onResetCenter;
  final VoidCallback onToggleSlope;
  final VoidCallback onToggleHaptics;

  const PinControlsBar({
    super.key,
    required this.zoomLevel,
    required this.reticleStyle,
    required this.slopeEnabled,
    required this.hapticsEnabled,
    required this.onZoomChanged,
    required this.onReticleChanged,
    required this.onNudge,
    required this.onResetCenter,
    required this.onToggleSlope,
    required this.onToggleHaptics,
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
              Icon(Icons.tune_rounded, size: 18, color: colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Optical Zoom & Reticle Controls',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<MagnifierZoomLevel>(
              segments: const [
                ButtonSegment(value: MagnifierZoomLevel.x1, label: Text('1x')),
                ButtonSegment(value: MagnifierZoomLevel.x2, label: Text('2x')),
                ButtonSegment(value: MagnifierZoomLevel.x4, label: Text('4x')),
              ],
              selected: {zoomLevel},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) {
                  onZoomChanged(set.first);
                }
              },
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: ReticleStyle.values.map((style) {
              final selected = reticleStyle == style;
              return ChoiceChip(
                label: Text(style.label, style: const TextStyle(fontSize: 11)),
                selected: selected,
                onSelected: (_) => onReticleChanged(style),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          // Precision Reticle Micro-Nudge Row
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                        'Micro-Nudge Crosshair',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Step ${(2.0 / zoomLevel.multiplier).toStringAsFixed(1)}m at ${zoomLevel.label}',
                        style: TextStyle(
                          fontSize: 10,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Nudge West',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed: () => onNudge(0.0, -2.0),
                ),
                IconButton(
                  tooltip: 'Nudge North',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.keyboard_arrow_up_rounded),
                  onPressed: () => onNudge(2.0, 0.0),
                ),
                IconButton(
                  tooltip: 'Reset to Center Pin',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.my_location_rounded,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  onPressed: onResetCenter,
                ),
                IconButton(
                  tooltip: 'Nudge South',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded),
                  onPressed: () => onNudge(-2.0, 0.0),
                ),
                IconButton(
                  tooltip: 'Nudge East',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: () => onNudge(0.0, 2.0),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilterChip(
                  avatar: Icon(
                    slopeEnabled ? Icons.terrain_rounded : Icons.gavel_rounded,
                    size: 16,
                  ),
                  label: Text(
                    slopeEnabled ? 'Slope Active' : 'Tour Legal',
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: slopeEnabled,
                  onSelected: (_) => onToggleSlope(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilterChip(
                  avatar: Icon(
                    hapticsEnabled
                        ? Icons.vibration_rounded
                        : Icons.notifications_off_outlined,
                    size: 16,
                  ),
                  label: Text(
                    hapticsEnabled ? 'Haptic Lock ON' : 'Haptics OFF',
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: hapticsEnabled,
                  onSelected: (_) => onToggleHaptics(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
