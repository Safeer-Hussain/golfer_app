import 'package:uuid/uuid.dart';

import '../../core/storage/database_helper.dart';
import '../../domain/entities/pin_magnifier_entity.dart';

class PinMagnifierRepository {
  final DatabaseHelper _db;
  final Uuid _uuid = const Uuid();
  final List<PinSightingLog> _memoryFallback = [];

  PinMagnifierRepository(this._db);

  Future<PinSightingLog> saveSighting({
    required String courseName,
    required PinMagnifierMeasurement measurement,
  }) async {
    final summary =
        'H${measurement.holeNumber} ${measurement.targetZone.label} ${measurement.rawDistanceYards}y '
        '(PL ${measurement.playsLikeDistanceYards}y) | ${measurement.zoomLevel.label} | ${measurement.recommendedClubName}';

    final log = PinSightingLog(
      id: _uuid.v4(),
      timestamp: DateTime.now(),
      holeNumber: measurement.holeNumber,
      courseName: courseName,
      zoomLabel: measurement.zoomLevel.label,
      reticleLabel: measurement.reticleStyle.label,
      targetZoneLabel: measurement.targetZone.label,
      rawDistanceYards: measurement.rawDistanceYards,
      playsLikeYards: measurement.playsLikeDistanceYards,
      bearingDegrees: measurement.bearingDegrees,
      compassDirection: measurement.compassDirection,
      confidencePercent: measurement.confidencePercent,
      recommendedClub: measurement.recommendedClubName,
      summaryText: summary,
    );

    _memoryFallback.insert(0, log);
    if (_memoryFallback.length > 30) {
      _memoryFallback.removeRange(30, _memoryFallback.length);
    }

    try {
      await _db.insertPinSightingLog(log.toJson());
    } catch (_) {
      // Retain in-memory fallback when SQLite is unavailable or reset
    }
    return log;
  }

  Future<List<PinSightingLog>> getRecentSightings() async {
    try {
      final maps = await _db.getPinSightingLogs();
      final dbItems = maps.map((m) => PinSightingLog.fromJson(m)).toList();
      if (dbItems.isNotEmpty) {
        return dbItems;
      }
    } catch (_) {
      // Fall back to in-memory sightings
    }
    return List<PinSightingLog>.unmodifiable(_memoryFallback);
  }

  Future<void> clearSightings() async {
    _memoryFallback.clear();
    try {
      await _db.clearPinSightingLogs();
    } catch (_) {}
  }
}
