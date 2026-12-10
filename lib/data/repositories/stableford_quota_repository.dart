import 'package:uuid/uuid.dart';

import '../../core/storage/database_helper.dart';
import '../../domain/entities/stableford_quota_entity.dart';

class StablefordQuotaRepository {
  final DatabaseHelper _db;
  final Uuid _uuid = const Uuid();
  final List<StablefordQuotaSnapshot> _memoryFallback = [];

  StablefordQuotaRepository(this._db);

  Future<StablefordQuotaSnapshot> saveSnapshot({
    required String courseName,
    required StablefordQuotaResult result,
  }) async {
    final leader = result.leader;
    final leaderName = leader?.playerName ?? 'No Leader';
    final leaderPoints = leader?.totalPoints ?? 0;
    final leaderQuota = leader?.targetQuota ?? 36;
    final leaderPaceDelta = leader?.paceDelta ?? 0.0;

    final deltaLabel = leader?.formattedPaceDelta ?? 'E';
    final snapshot = StablefordQuotaSnapshot(
      id: _uuid.v4(),
      timestamp: DateTime.now(),
      courseName: courseName,
      pointScaleLabel: result.pointScale.label,
      leaderName: leaderName,
      leaderPoints: leaderPoints,
      leaderQuota: leaderQuota,
      leaderPaceDelta: leaderPaceDelta,
      holesCompleted: result.completedHolesCount,
      summaryText:
          '$leaderName ($leaderPoints/$leaderQuota pts, Pace $deltaLabel) thru ${result.completedHolesCount}H',
    );

    _memoryFallback.insert(0, snapshot);
    if (_memoryFallback.length > 30) {
      _memoryFallback.removeRange(30, _memoryFallback.length);
    }

    try {
      await _db.insertQuotaLog(snapshot.toJson());
    } catch (_) {
      // Fallback gracefully when DB connection is closed or mocked in isolation
    }
    return snapshot;
  }

  Future<List<StablefordQuotaSnapshot>> getRecentSnapshots() async {
    try {
      final maps = await _db.getQuotaLogs();
      final dbItems = maps
          .map((m) => StablefordQuotaSnapshot.fromJson(m))
          .toList();
      if (dbItems.isNotEmpty) {
        return dbItems;
      }
    } catch (_) {
      // Fall back to cached session snapshots if DB unavailable
    }
    return List<StablefordQuotaSnapshot>.unmodifiable(_memoryFallback);
  }

  Future<void> clearSnapshots() async {
    _memoryFallback.clear();
    try {
      await _db.clearQuotaLogs();
    } catch (_) {}
  }
}
