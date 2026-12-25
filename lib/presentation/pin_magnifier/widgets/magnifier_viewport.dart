import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/utils/yardage_formatter.dart';
import '../../../domain/entities/pin_magnifier_entity.dart';

class MagnifierViewport extends StatelessWidget {
  final PinMagnifierMeasurement measurement;
  final String unitSystem;
  final double frontPinNorthMeters;
  final double frontPinEastMeters;
  final double backPinNorthMeters;
  final double backPinEastMeters;
  final void Function(double deltaNorthMeters, double deltaEastMeters) onPan;
  final VoidCallback onDoubleTapLock;
  final double height;

  const MagnifierViewport({
    super.key,
    required this.measurement,
    required this.unitSystem,
    required this.frontPinNorthMeters,
    required this.frontPinEastMeters,
    required this.backPinNorthMeters,
    required this.backPinEastMeters,
    required this.onPan,
    required this.onDoubleTapLock,
    this.height = 250,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final unit = YardageFormatter.unitLabel(unitSystem);
    final zoom = measurement.zoomLevel.multiplier;

    final statusBg = switch (measurement.status) {
      PinSeekerStatus.locked => colorScheme.primaryContainer,
      PinSeekerStatus.acquiring => colorScheme.tertiaryContainer,
      PinSeekerStatus.scanning => colorScheme.surfaceContainerHighest,
    };
    final statusFg = switch (measurement.status) {
      PinSeekerStatus.locked => colorScheme.onPrimaryContainer,
      PinSeekerStatus.acquiring => colorScheme.onTertiaryContainer,
      PinSeekerStatus.scanning => colorScheme.onSurfaceVariant,
    };

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: measurement.isLocked
              ? colorScheme.primary
              : colorScheme.outlineVariant,
          width: measurement.isLocked ? 2.0 : 1.2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(17),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onDoubleTap: onDoubleTapLock,
          onPanUpdate: (details) {
            final metersPerPixel = 0.24 / zoom;
            // Moving finger down looks further north; moving right looks further west
            final deltaNorth = details.delta.dy * metersPerPixel;
            final deltaEast = -details.delta.dx * metersPerPixel;
            onPan(deltaNorth, deltaEast);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _OpticalScopePainter(
                  measurement: measurement,
                  colorScheme: colorScheme,
                  frontPinNorth: frontPinNorthMeters,
                  frontPinEast: frontPinEastMeters,
                  backPinNorth: backPinNorthMeters,
                  backPinEast: backPinEastMeters,
                ),
              ),
              // Top HUD Bar
              Positioned(
                top: 10,
                left: 10,
                right: 10,
                child: Row(
                  children: [
                    _HudBadge(
                      icon: Icons.zoom_in_rounded,
                      label: measurement.zoomLevel.label,
                      bgColor: colorScheme.surfaceContainer.withValues(
                        alpha: 0.9,
                      ),
                      fgColor: colorScheme.onSurface,
                      borderColor: colorScheme.outlineVariant,
                    ),
                    const SizedBox(width: 6),
                    _HudBadge(
                      icon: measurement.slopeEnabled
                          ? Icons.terrain_rounded
                          : Icons.gavel_rounded,
                      label: measurement.slopeEnabled
                          ? 'SLOPE ON'
                          : 'TOUR LEGAL',
                      bgColor: measurement.slopeEnabled
                          ? colorScheme.secondaryContainer.withValues(
                              alpha: 0.92,
                            )
                          : colorScheme.surfaceContainerHighest.withValues(
                              alpha: 0.92,
                            ),
                      fgColor: measurement.slopeEnabled
                          ? colorScheme.onSecondaryContainer
                          : colorScheme.onSurface,
                      borderColor: colorScheme.outlineVariant,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: measurement.isLocked
                              ? colorScheme.primary
                              : colorScheme.outlineVariant,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            measurement.isLocked
                                ? Icons.vibration_rounded
                                : Icons.radar_rounded,
                            size: 13,
                            color: statusFg,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            measurement.status.label.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: statusFg,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Bottom HUD Bar
              Positioned(
                bottom: 10,
                left: 10,
                right: 10,
                child: Row(
                  children: [
                    _HudBadge(
                      icon: Icons.explore_outlined,
                      label: measurement.formattedBearing,
                      bgColor: colorScheme.surfaceContainer.withValues(
                        alpha: 0.9,
                      ),
                      fgColor: colorScheme.onSurface,
                      borderColor: colorScheme.outlineVariant,
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${YardageFormatter.formatNumber(measurement.effectiveDistanceYards, unitSystem)} $unit',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HudBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;
  final Color borderColor;

  const _HudBadge({
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fgColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _OpticalScopePainter extends CustomPainter {
  final PinMagnifierMeasurement measurement;
  final ColorScheme colorScheme;
  final double frontPinNorth;
  final double frontPinEast;
  final double backPinNorth;
  final double backPinEast;

  _OpticalScopePainter({
    required this.measurement,
    required this.colorScheme,
    required this.frontPinNorth,
    required this.frontPinEast,
    required this.backPinNorth,
    required this.backPinEast,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final zoom = measurement.zoomLevel.multiplier;
    final pxPerMeter = 4.2 * zoom;

    // Offset transforms so current reticle target sits exactly at lens center
    Offset worldToScreen(double northMeters, double eastMeters) {
      final dx = (eastMeters - measurement.offsetEastMeters) * pxPerMeter;
      final dy = -(northMeters - measurement.offsetNorthMeters) * pxPerMeter;
      return Offset(center.dx + dx, center.dy + dy);
    }

    // Background fairway field
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = colorScheme.surfaceContainerLow,
    );

    // Subtle distance range grid scaled with zoom
    final gridPaint = Paint()
      ..color = colorScheme.outlineVariant.withValues(alpha: 0.25)
      ..strokeWidth = 0.8;
    const gridSpacingMeters = 5.0;
    for (var m = -30.0; m <= 30.0; m += gridSpacingMeters) {
      final pH1 = worldToScreen(m, -30);
      final pH2 = worldToScreen(m, 30);
      canvas.drawLine(pH1, pH2, gridPaint);

      final pV1 = worldToScreen(-30, m);
      final pV2 = worldToScreen(30, m);
      canvas.drawLine(pV1, pV2, gridPaint);
    }

    final greenOrigin = worldToScreen(0, 0);

    // Approach apron strip leading into green
    final apronRect = Rect.fromCenter(
      center: Offset(greenOrigin.dx, greenOrigin.dy + 22 * pxPerMeter),
      width: 18 * pxPerMeter,
      height: 28 * pxPerMeter,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(apronRect, Radius.circular(6 * pxPerMeter)),
      Paint()..color = colorScheme.secondaryContainer.withValues(alpha: 0.35),
    );

    // Greenside bunkers flanking green
    final bunkerPaint = Paint()
      ..color = colorScheme.tertiaryContainer.withValues(alpha: 0.55);
    final leftBunkerCenter = worldToScreen(-4, -18);
    final rightBunkerCenter = worldToScreen(7, 17);
    canvas.drawOval(
      Rect.fromCenter(
        center: leftBunkerCenter,
        width: 8 * pxPerMeter,
        height: 11 * pxPerMeter,
      ),
      bunkerPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: rightBunkerCenter,
        width: 7 * pxPerMeter,
        height: 9 * pxPerMeter,
      ),
      bunkerPaint,
    );

    // Green collar
    final collarRect = Rect.fromCenter(
      center: greenOrigin,
      width: 28 * pxPerMeter,
      height: 36 * pxPerMeter,
    );
    canvas.drawOval(
      collarRect,
      Paint()..color = colorScheme.primaryContainer.withValues(alpha: 0.45),
    );

    // Putting surface
    final surfaceRect = Rect.fromCenter(
      center: greenOrigin,
      width: 24 * pxPerMeter,
      height: 32 * pxPerMeter,
    );
    canvas.drawOval(
      surfaceRect,
      Paint()..color = colorScheme.primaryContainer.withValues(alpha: 0.85),
    );

    // Contour rings on green
    final contourPaint = Paint()
      ..color = colorScheme.primary.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    for (final factor in [0.75, 0.5, 0.28]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: greenOrigin,
          width: 24 * pxPerMeter * factor,
          height: 32 * pxPerMeter * factor,
        ),
        contourPaint,
      );
    }

    // Front and Back edge markers
    final frontPt = worldToScreen(frontPinNorth, frontPinEast);
    final backPt = worldToScreen(backPinNorth, backPinEast);
    final markerPaint = Paint()..color = colorScheme.secondary;
    canvas.drawCircle(frontPt, 3.8, markerPaint);
    canvas.drawCircle(backPt, 3.8, markerPaint);

    final edgeStroke = Paint()
      ..color = colorScheme.onSecondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawCircle(frontPt, 3.8, edgeStroke);
    canvas.drawCircle(backPt, 3.8, edgeStroke);

    // Center flagstick marker
    final pinPaint = Paint()
      ..color = colorScheme.error
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      greenOrigin,
      Offset(greenOrigin.dx, greenOrigin.dy - 18),
      pinPaint,
    );
    final flagPath = Path()
      ..moveTo(greenOrigin.dx, greenOrigin.dy - 18)
      ..lineTo(greenOrigin.dx + 12, greenOrigin.dy - 13)
      ..lineTo(greenOrigin.dx, greenOrigin.dy - 8)
      ..close();
    canvas.drawPath(flagPath, Paint()..color = colorScheme.error);
    canvas.drawCircle(greenOrigin, 3.5, Paint()..color = colorScheme.onSurface);

    // Optical Lens Circular Vignette Framing
    final scopeRadius = math.min(size.width, size.height) * 0.44;
    final lensRingPaint = Paint()
      ..color = colorScheme.outline.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, scopeRadius, lensRingPaint);

    // Reticle overlay locked at optical lens center
    final reticleColor = measurement.isLocked
        ? colorScheme.primary
        : (measurement.status == PinSeekerStatus.acquiring
              ? colorScheme.tertiary
              : colorScheme.onSurface);
    final reticlePaint = Paint()
      ..color = reticleColor
      ..strokeWidth = measurement.isLocked ? 2.0 : 1.5
      ..style = PaintingStyle.stroke;

    // Outer reticle arms
    final gap = 10.0;
    final arm = scopeRadius * 0.62;
    canvas.drawLine(
      Offset(center.dx - arm, center.dy),
      Offset(center.dx - gap, center.dy),
      reticlePaint,
    );
    canvas.drawLine(
      Offset(center.dx + gap, center.dy),
      Offset(center.dx + arm, center.dy),
      reticlePaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - arm),
      Offset(center.dx, center.dy - gap),
      reticlePaint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy + gap),
      Offset(center.dx, center.dy + arm),
      reticlePaint,
    );

    if (measurement.reticleStyle == ReticleStyle.pinSeeker) {
      final ringRadius = measurement.isLocked ? 22.0 : 28.0;
      canvas.drawCircle(center, ringRadius, reticlePaint);
      if (measurement.isLocked) {
        canvas.drawCircle(
          center,
          ringRadius + 7,
          Paint()
            ..color = colorScheme.primary.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    } else if (measurement.reticleStyle == ReticleStyle.brackets) {
      const bSize = 24.0;
      const bLen = 8.0;
      final path = Path()
        ..moveTo(center.dx - bSize, center.dy - bSize + bLen)
        ..lineTo(center.dx - bSize, center.dy - bSize)
        ..lineTo(center.dx - bSize + bLen, center.dy - bSize)
        ..moveTo(center.dx + bSize - bLen, center.dy - bSize)
        ..lineTo(center.dx + bSize, center.dy - bSize)
        ..lineTo(center.dx + bSize, center.dy - bSize + bLen)
        ..moveTo(center.dx - bSize, center.dy + bSize - bLen)
        ..lineTo(center.dx - bSize, center.dy + bSize)
        ..lineTo(center.dx - bSize + bLen, center.dy + bSize)
        ..moveTo(center.dx + bSize - bLen, center.dy + bSize)
        ..lineTo(center.dx + bSize, center.dy + bSize)
        ..lineTo(center.dx + bSize, center.dy + bSize - bLen);
      canvas.drawPath(path, reticlePaint);
    } else {
      // Crosshair tick marks
      for (final offset in [-22.0, -14.0, 14.0, 22.0]) {
        canvas.drawLine(
          Offset(center.dx + offset, center.dy - 4),
          Offset(center.dx + offset, center.dy + 4),
          reticlePaint,
        );
        canvas.drawLine(
          Offset(center.dx - 4, center.dy + offset),
          Offset(center.dx + 4, center.dy + offset),
          reticlePaint,
        );
      }
    }

    // Center pinpoint dot
    canvas.drawCircle(center, 2.5, Paint()..color = reticleColor);
  }

  @override
  bool shouldRepaint(covariant _OpticalScopePainter oldDelegate) {
    return oldDelegate.measurement != measurement ||
        oldDelegate.colorScheme != colorScheme ||
        oldDelegate.frontPinNorth != frontPinNorth ||
        oldDelegate.frontPinEast != frontPinEast ||
        oldDelegate.backPinNorth != backPinNorth ||
        oldDelegate.backPinEast != backPinEast;
  }
}
