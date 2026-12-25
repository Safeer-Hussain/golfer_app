enum MagnifierZoomLevel {
  x1('1x', 1.0, 'Wide Overview'),
  x2('2x', 2.0, '2x Precision Zoom'),
  x4('4x', 4.0, '4x Ultra Pin Zoom');

  final String label;
  final double multiplier;
  final String description;

  const MagnifierZoomLevel(this.label, this.multiplier, this.description);
}

enum ReticleStyle {
  crosshair('Crosshair', 'Fine optical center crosshair'),
  pinSeeker('Pin Seeker', 'Priority flagstick acquisition ring'),
  brackets('Brackets', 'Stadia yardage bracketing reticle');

  final String label;
  final String description;

  const ReticleStyle(this.label, this.description);
}

enum PinTargetZone {
  front('Front', 'Front Green Edge'),
  center('Center', 'Center Flagstick'),
  back('Back', 'Back Green Edge'),
  custom('Custom', 'Manual Crosshair');

  final String label;
  final String fullLabel;

  const PinTargetZone(this.label, this.fullLabel);
}

enum PinSeekerStatus {
  scanning('Scanning'),
  acquiring('Acquiring Pin'),
  locked('Pin Locked');

  final String label;

  const PinSeekerStatus(this.label);
}

class PinMagnifierMeasurement {
  final int holeNumber;
  final int par;
  final MagnifierZoomLevel zoomLevel;
  final ReticleStyle reticleStyle;
  final PinTargetZone targetZone;
  final int rawDistanceYards;
  final int playsLikeDistanceYards;
  final int frontDistanceYards;
  final int backDistanceYards;
  final int slopeAdjustmentYards;
  final int windAdjustmentYards;
  final double offsetNorthMeters;
  final double offsetEastMeters;
  final double distanceToPinMeters;
  final double bearingDegrees;
  final String compassDirection;
  final PinSeekerStatus status;
  final int confidencePercent;
  final bool slopeEnabled;
  final int elevationFeet;
  final double windSpeedMph;
  final String windDirection;
  final String recommendedClubName;
  final bool isLocked;

  const PinMagnifierMeasurement({
    required this.holeNumber,
    required this.par,
    required this.zoomLevel,
    required this.reticleStyle,
    required this.targetZone,
    required this.rawDistanceYards,
    required this.playsLikeDistanceYards,
    required this.frontDistanceYards,
    required this.backDistanceYards,
    required this.slopeAdjustmentYards,
    required this.windAdjustmentYards,
    required this.offsetNorthMeters,
    required this.offsetEastMeters,
    required this.distanceToPinMeters,
    required this.bearingDegrees,
    required this.compassDirection,
    required this.status,
    required this.confidencePercent,
    required this.slopeEnabled,
    required this.elevationFeet,
    required this.windSpeedMph,
    required this.windDirection,
    required this.recommendedClubName,
    required this.isLocked,
  });

  int get effectiveDistanceYards =>
      slopeEnabled ? playsLikeDistanceYards : rawDistanceYards;

  int get totalAdjustmentYards => slopeAdjustmentYards + windAdjustmentYards;

  String get formattedBearing =>
      '${bearingDegrees.round().toString().padLeft(3, '0')} deg $compassDirection';
}

class PinSightingLog {
  final String id;
  final DateTime timestamp;
  final int holeNumber;
  final String courseName;
  final String zoomLabel;
  final String reticleLabel;
  final String targetZoneLabel;
  final int rawDistanceYards;
  final int playsLikeYards;
  final double bearingDegrees;
  final String compassDirection;
  final int confidencePercent;
  final String recommendedClub;
  final String summaryText;

  const PinSightingLog({
    required this.id,
    required this.timestamp,
    required this.holeNumber,
    required this.courseName,
    required this.zoomLabel,
    required this.reticleLabel,
    required this.targetZoneLabel,
    required this.rawDistanceYards,
    required this.playsLikeYards,
    required this.bearingDegrees,
    required this.compassDirection,
    required this.confidencePercent,
    required this.recommendedClub,
    required this.summaryText,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'hole_number': holeNumber,
      'course_name': courseName,
      'zoom_label': zoomLabel,
      'reticle_label': reticleLabel,
      'target_zone_label': targetZoneLabel,
      'raw_distance_yards': rawDistanceYards,
      'plays_like_yards': playsLikeYards,
      'bearing_degrees': bearingDegrees,
      'compass_direction': compassDirection,
      'confidence_percent': confidencePercent,
      'recommended_club': recommendedClub,
      'summary_text': summaryText,
    };
  }

  factory PinSightingLog.fromJson(Map<String, dynamic> json) {
    return PinSightingLog(
      id: json['id'] as String,
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      holeNumber: (json['hole_number'] as num?)?.toInt() ?? 1,
      courseName: json['course_name'] as String? ?? '',
      zoomLabel: json['zoom_label'] as String? ?? '2x',
      reticleLabel: json['reticle_label'] as String? ?? 'Pin Seeker',
      targetZoneLabel: json['target_zone_label'] as String? ?? 'Center',
      rawDistanceYards: (json['raw_distance_yards'] as num?)?.toInt() ?? 0,
      playsLikeYards: (json['plays_like_yards'] as num?)?.toInt() ?? 0,
      bearingDegrees: (json['bearing_degrees'] as num?)?.toDouble() ?? 0.0,
      compassDirection: json['compass_direction'] as String? ?? 'N',
      confidencePercent: (json['confidence_percent'] as num?)?.toInt() ?? 90,
      recommendedClub: json['recommended_club'] as String? ?? '7-Iron',
      summaryText: json['summary_text'] as String? ?? '',
    );
  }
}
