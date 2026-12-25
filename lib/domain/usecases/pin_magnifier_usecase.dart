import 'dart:math' as math;

import 'package:latlong2/latlong.dart';

import '../../data/models/club_model.dart';
import '../entities/hole_entity.dart';
import '../entities/pin_magnifier_entity.dart';

class PinMagnifierUseCase {
  static const double metersToYards = 1.09361;
  static const double maxReticleRadiusMeters = 24.0;
  static const double metersPerDegreeLat = 111320.0;

  final Distance _distance = const Distance();

  double clampOffset(double value) {
    return value.clamp(-maxReticleRadiusMeters, maxReticleRadiusMeters);
  }

  /// Resolves the reticle geographic coordinate offset from the hole's green center.
  LatLng computeReticleCoordinate({
    required LatLng greenCenter,
    required double offsetNorthMeters,
    required double offsetEastMeters,
  }) {
    final latOffset = offsetNorthMeters / metersPerDegreeLat;
    final cosLat = math.cos(greenCenter.latitude * (math.pi / 180.0));
    final safeCos = cosLat.abs() < 0.01 ? 0.01 : cosLat;
    final lngOffset = offsetEastMeters / (metersPerDegreeLat * safeCos);

    return LatLng(
      greenCenter.latitude + latOffset,
      greenCenter.longitude + lngOffset,
    );
  }

  /// Returns the (northMeters, eastMeters) offset of a target point relative to green center.
  (double northMeters, double eastMeters) computeOffsetFromCenter({
    required LatLng greenCenter,
    required LatLng targetPoint,
  }) {
    final northMeters =
        (targetPoint.latitude - greenCenter.latitude) * metersPerDegreeLat;
    final cosLat = math.cos(greenCenter.latitude * (math.pi / 180.0));
    final safeCos = cosLat.abs() < 0.01 ? 0.01 : cosLat;
    final eastMeters =
        (targetPoint.longitude - greenCenter.longitude) *
        metersPerDegreeLat *
        safeCos;
    return (clampOffset(northMeters), clampOffset(eastMeters));
  }

  /// Calculates precise compass bearing in degrees [0, 360) from origin to target.
  double calculateBearingDegrees(LatLng origin, LatLng target) {
    final lat1 = origin.latitude * (math.pi / 180.0);
    final lat2 = target.latitude * (math.pi / 180.0);
    final dLng = (target.longitude - origin.longitude) * (math.pi / 180.0);

    final y = math.sin(dLng) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);
    final raw = math.atan2(y, x) * (180.0 / math.pi);
    return (raw + 360.0) % 360.0;
  }

  static String bearingToCompass(double degrees) {
    final normalized = (degrees % 360.0 + 360.0) % 360.0;
    const labels = [
      'N',
      'NNE',
      'NE',
      'ENE',
      'E',
      'ESE',
      'SE',
      'SSE',
      'S',
      'SSW',
      'SW',
      'WSW',
      'W',
      'WNW',
      'NW',
      'NNW',
    ];
    final idx = ((normalized + 11.25) / 22.5).floor() % 16;
    return labels[idx];
  }

  /// Evaluates nearest club recommendation from the golfer's bag for the target yardage.
  String recommendClub({
    required int effectiveYards,
    required List<ClubModel> clubs,
  }) {
    if (effectiveYards <= 25) return 'Putter';
    final candidates = clubs.isEmpty
        ? ClubModel.default14Clubs
        : List<ClubModel>.from(clubs);
    final nonPutters = candidates
        .where((c) => !c.name.toLowerCase().contains('putter'))
        .toList();
    final pool = nonPutters.isEmpty ? candidates : nonPutters;

    ClubModel best = pool.first;
    var bestDelta = (best.carryYards - effectiveYards).abs();
    for (final club in pool.skip(1)) {
      final delta = (club.carryYards - effectiveYards).abs();
      if (delta < bestDelta) {
        best = club;
        bestDelta = delta;
      }
    }
    return best.name;
  }

  PinMagnifierMeasurement evaluateSighting({
    required HoleEntity hole,
    required LatLng originLocation,
    required MagnifierZoomLevel zoomLevel,
    required ReticleStyle reticleStyle,
    required PinTargetZone targetZone,
    required double offsetNorthMeters,
    required double offsetEastMeters,
    required bool slopeEnabled,
    required List<ClubModel> clubs,
    required bool explicitLockConfirmed,
  }) {
    final clampedNorth = clampOffset(offsetNorthMeters);
    final clampedEast = clampOffset(offsetEastMeters);

    final reticlePoint = computeReticleCoordinate(
      greenCenter: hole.greenLocation,
      offsetNorthMeters: clampedNorth,
      offsetEastMeters: clampedEast,
    );

    final rawMeters = _distance.as(
      LengthUnit.Meter,
      originLocation,
      reticlePoint,
    );
    final rawYards = math.max(1, (rawMeters * metersToYards).round());

    final frontYards = math.max(
      1,
      (_distance.as(LengthUnit.Meter, originLocation, hole.frontPinLocation) *
              metersToYards)
          .round(),
    );
    final backYards = math.max(
      1,
      (_distance.as(LengthUnit.Meter, originLocation, hole.backPinLocation) *
              metersToYards)
          .round(),
    );

    final slopeAdj = slopeEnabled
        ? (hole.elevationChangeFeet / 3.0).round()
        : 0;
    final windAdj = slopeEnabled
        ? (hole.windSpeedMph > 12 ? 6 : (hole.windSpeedMph > 7 ? 3 : 1))
        : 0;
    final playsLikeYards = math.max(1, rawYards + slopeAdj + windAdj);

    final bearing = calculateBearingDegrees(originLocation, reticlePoint);
    final compass = bearingToCompass(bearing);

    // Distance to nearest active pin marker (Front / Center / Back)
    final distToCenter = _distance.as(
      LengthUnit.Meter,
      reticlePoint,
      hole.greenLocation,
    );
    final distToFront = _distance.as(
      LengthUnit.Meter,
      reticlePoint,
      hole.frontPinLocation,
    );
    final distToBack = _distance.as(
      LengthUnit.Meter,
      reticlePoint,
      hole.backPinLocation,
    );

    final referencePinDistance = switch (targetZone) {
      PinTargetZone.front => distToFront,
      PinTargetZone.back => distToBack,
      PinTargetZone.center => distToCenter,
      PinTargetZone.custom => math.min(
        distToCenter,
        math.min(distToFront, distToBack),
      ),
    };

    // Higher optical zoom sharpens acquisition confidence
    final lockThreshold = reticleStyle == ReticleStyle.pinSeeker ? 4.0 : 2.8;
    final acquireThreshold = reticleStyle == ReticleStyle.pinSeeker
        ? 10.5
        : 8.0;

    final PinSeekerStatus status;
    final int confidence;
    if (explicitLockConfirmed || referencePinDistance <= lockThreshold) {
      status = PinSeekerStatus.locked;
      final baseConf = (99 - (referencePinDistance * 1.4).round()).clamp(
        88,
        99,
      );
      final zoomBonus = zoomLevel == MagnifierZoomLevel.x4
          ? 2
          : (zoomLevel == MagnifierZoomLevel.x2 ? 1 : 0);
      confidence = (baseConf + zoomBonus).clamp(90, 99);
    } else if (referencePinDistance <= acquireThreshold) {
      status = PinSeekerStatus.acquiring;
      final rawConf = (84 - (referencePinDistance * 2.5).round()).clamp(58, 86);
      confidence = rawConf;
    } else {
      status = PinSeekerStatus.scanning;
      final rawConf = (56 - (referencePinDistance * 1.2).round()).clamp(25, 56);
      confidence = rawConf;
    }

    final effectiveYards = slopeEnabled ? playsLikeYards : rawYards;
    final club = recommendClub(effectiveYards: effectiveYards, clubs: clubs);

    return PinMagnifierMeasurement(
      holeNumber: hole.holeNumber,
      par: hole.par,
      zoomLevel: zoomLevel,
      reticleStyle: reticleStyle,
      targetZone: targetZone,
      rawDistanceYards: rawYards,
      playsLikeDistanceYards: playsLikeYards,
      frontDistanceYards: frontYards,
      backDistanceYards: backYards,
      slopeAdjustmentYards: slopeAdj,
      windAdjustmentYards: windAdj,
      offsetNorthMeters: clampedNorth,
      offsetEastMeters: clampedEast,
      distanceToPinMeters: distToCenter,
      bearingDegrees: bearing,
      compassDirection: compass,
      status: status,
      confidencePercent: confidence,
      slopeEnabled: slopeEnabled,
      elevationFeet: hole.elevationChangeFeet,
      windSpeedMph: hole.windSpeedMph,
      windDirection: hole.windDirection,
      recommendedClubName: club,
      isLocked: status == PinSeekerStatus.locked,
    );
  }
}
