enum StablefordPointScale {
  standard('Standard Quota', 'Bogey 1, Par 2, Birdie 3, Eagle 4, Albatross 5'),
  chicagoBonus(
    'Chicago Bonus',
    'Bogey 1, Par 2, Birdie 4, Eagle 8, Albatross 12',
  );

  final String label;
  final String summary;

  const StablefordPointScale(this.label, this.summary);
}

enum QuotaCalculationBasis {
  handicapIndex('Handicap Index', 'Quota = 36 - Handicap Index'),
  courseHandicap('Course Handicap', 'Quota = 36 - Course Handicap');

  final String label;
  final String summary;

  const QuotaCalculationBasis(this.label, this.summary);
}

class HoleQuotaScore {
  final int holeNumber;
  final int par;
  final int strokeIndex;
  final Map<String, int> playerGrossScores;
  final Map<String, int> playerPointsEarned;
  final Map<String, int> playerCumulativePoints;
  final Map<String, double> playerPaceDeltaAtHole;
  final bool isPending;

  const HoleQuotaScore({
    required this.holeNumber,
    required this.par,
    required this.strokeIndex,
    required this.playerGrossScores,
    required this.playerPointsEarned,
    required this.playerCumulativePoints,
    required this.playerPaceDeltaAtHole,
    required this.isPending,
  });
}

class PlayerQuotaStanding {
  final String playerId;
  final String playerName;
  final double handicapIndex;
  final int courseHandicap;
  final int targetQuota;
  final int totalPoints;
  final int holesCompleted;
  final double expectedPointsAtCurrentPace;
  final double paceDelta;
  final int quotaDeficit;
  final int pointsRemainingToQuota;
  final double projectedFinalPoints;
  final double projectedQuotaDelta;
  final int eaglesOrBetterCount;
  final int birdiesCount;
  final int parsCount;
  final int bogeysCount;
  final int zeroPointHolesCount;
  final double netPurseBalance;

  const PlayerQuotaStanding({
    required this.playerId,
    required this.playerName,
    required this.handicapIndex,
    required this.courseHandicap,
    required this.targetQuota,
    required this.totalPoints,
    required this.holesCompleted,
    required this.expectedPointsAtCurrentPace,
    required this.paceDelta,
    required this.quotaDeficit,
    required this.pointsRemainingToQuota,
    required this.projectedFinalPoints,
    required this.projectedQuotaDelta,
    required this.eaglesOrBetterCount,
    required this.birdiesCount,
    required this.parsCount,
    required this.bogeysCount,
    required this.zeroPointHolesCount,
    required this.netPurseBalance,
  });

  bool get isAheadOfPace => paceDelta >= 0;
  bool get hasClearedQuota => totalPoints >= targetQuota;

  String get formattedPaceDelta {
    if (paceDelta.abs() < 0.05) return 'E';
    final sign = paceDelta > 0 ? '+' : '';
    return '$sign${paceDelta.toStringAsFixed(1)}';
  }

  String get formattedQuotaDeficit {
    if (quotaDeficit == 0) return 'E';
    return quotaDeficit > 0 ? '+$quotaDeficit' : '$quotaDeficit';
  }

  String get statusLabel {
    if (holesCompleted == 0) return 'Not Started';
    if (hasClearedQuota) return 'Quota Cleared';
    if (paceDelta > 0.25) return 'Ahead of Pace';
    if (paceDelta < -0.25) return 'Deficit';
    return 'On Quota Pace';
  }
}

class StablefordQuotaResult {
  final StablefordPointScale pointScale;
  final QuotaCalculationBasis basis;
  final double stakePerPoint;
  final int baseQuota;
  final int totalHolesCount;
  final int completedHolesCount;
  final List<HoleQuotaScore> holeResults;
  final List<PlayerQuotaStanding> standings;

  const StablefordQuotaResult({
    required this.pointScale,
    required this.basis,
    required this.stakePerPoint,
    required this.baseQuota,
    required this.totalHolesCount,
    required this.completedHolesCount,
    required this.holeResults,
    required this.standings,
  });

  PlayerQuotaStanding? get leader =>
      standings.isNotEmpty ? standings.first : null;
}

class StablefordQuotaSnapshot {
  final String id;
  final DateTime timestamp;
  final String courseName;
  final String pointScaleLabel;
  final String leaderName;
  final int leaderPoints;
  final int leaderQuota;
  final double leaderPaceDelta;
  final int holesCompleted;
  final String summaryText;

  const StablefordQuotaSnapshot({
    required this.id,
    required this.timestamp,
    required this.courseName,
    required this.pointScaleLabel,
    required this.leaderName,
    required this.leaderPoints,
    required this.leaderQuota,
    required this.leaderPaceDelta,
    required this.holesCompleted,
    required this.summaryText,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'course_name': courseName,
      'point_scale': pointScaleLabel,
      'leader_name': leaderName,
      'leader_points': leaderPoints,
      'leader_quota': leaderQuota,
      'leader_pace_delta': leaderPaceDelta,
      'holes_completed': holesCompleted,
      'summary_text': summaryText,
    };
  }

  factory StablefordQuotaSnapshot.fromJson(Map<String, dynamic> json) {
    return StablefordQuotaSnapshot(
      id: json['id'] as String,
      timestamp:
          DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      courseName: json['course_name'] as String? ?? '',
      pointScaleLabel: json['point_scale'] as String? ?? '',
      leaderName: json['leader_name'] as String? ?? '',
      leaderPoints: (json['leader_points'] as num?)?.toInt() ?? 0,
      leaderQuota: (json['leader_quota'] as num?)?.toInt() ?? 36,
      leaderPaceDelta: (json['leader_pace_delta'] as num?)?.toDouble() ?? 0.0,
      holesCompleted: (json['holes_completed'] as num?)?.toInt() ?? 0,
      summaryText: json['summary_text'] as String? ?? '',
    );
  }
}
