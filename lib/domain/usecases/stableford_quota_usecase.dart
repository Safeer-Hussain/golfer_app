import '../../data/models/player_model.dart';
import '../entities/hole_entity.dart';
import '../entities/stableford_quota_entity.dart';

class StablefordQuotaUseCase {
  static const int defaultBaseQuota = 36;

  int calculateTargetQuota({
    required double handicapIndex,
    required int courseHandicap,
    QuotaCalculationBasis basis = QuotaCalculationBasis.handicapIndex,
    int baseQuota = defaultBaseQuota,
  }) {
    final effectiveHandicap = basis == QuotaCalculationBasis.handicapIndex
        ? handicapIndex.round()
        : courseHandicap;
    return baseQuota - effectiveHandicap;
  }

  int calculateHolePoints({
    required int grossStrokes,
    required int par,
    StablefordPointScale scale = StablefordPointScale.standard,
  }) {
    if (grossStrokes <= 0) return 0;

    final diff = grossStrokes - par;
    if (scale == StablefordPointScale.chicagoBonus) {
      if (diff <= -3) return 12;
      if (diff == -2) return 8;
      if (diff == -1) return 4;
      if (diff == 0) return 2;
      if (diff == 1) return 1;
      return 0;
    }

    if (diff <= -3) return 5;
    if (diff == -2) return 4;
    if (diff == -1) return 3;
    if (diff == 0) return 2;
    if (diff == 1) return 1;
    return 0;
  }

  StablefordQuotaResult evaluateFlightQuota({
    required List<HoleEntity> holes,
    required List<PlayerModel> players,
    required Map<String, List<int>> playerScores,
    required Map<String, int> playerCourseHandicaps,
    StablefordPointScale pointScale = StablefordPointScale.standard,
    QuotaCalculationBasis basis = QuotaCalculationBasis.handicapIndex,
    double stakePerPoint = 2.0,
    int baseQuota = defaultBaseQuota,
  }) {
    if (players.isEmpty || holes.isEmpty) {
      return StablefordQuotaResult(
        pointScale: pointScale,
        basis: basis,
        stakePerPoint: stakePerPoint,
        baseQuota: baseQuota,
        totalHolesCount: holes.length,
        completedHolesCount: 0,
        holeResults: const [],
        standings: const [],
      );
    }

    final totalHoles = holes.length;
    final targetQuotaByPlayer = <String, int>{};
    final cumulativeByPlayer = <String, int>{};
    final holesPlayedByPlayer = <String, int>{};
    final eaglesByPlayer = <String, int>{};
    final birdiesByPlayer = <String, int>{};
    final parsByPlayer = <String, int>{};
    final bogeysByPlayer = <String, int>{};
    final zerosByPlayer = <String, int>{};

    for (final player in players) {
      final courseHcp =
          playerCourseHandicaps[player.id] ?? player.courseHandicap;
      targetQuotaByPlayer[player.id] = calculateTargetQuota(
        handicapIndex: player.handicapIndex,
        courseHandicap: courseHcp,
        basis: basis,
        baseQuota: baseQuota,
      );
      cumulativeByPlayer[player.id] = 0;
      holesPlayedByPlayer[player.id] = 0;
      eaglesByPlayer[player.id] = 0;
      birdiesByPlayer[player.id] = 0;
      parsByPlayer[player.id] = 0;
      bogeysByPlayer[player.id] = 0;
      zerosByPlayer[player.id] = 0;
    }

    final holeResults = <HoleQuotaScore>[];
    var flightCompletedHoles = 0;

    for (var i = 0; i < totalHoles; i++) {
      final hole = holes[i];
      final holeGross = <String, int>{};
      final holePoints = <String, int>{};
      final holeCumulative = <String, int>{};
      final holePaceDelta = <String, double>{};
      var allPlayersHaveScore = true;

      for (final player in players) {
        final scores = playerScores[player.id];
        final gross = (scores != null && i < scores.length) ? scores[i] : 0;
        holeGross[player.id] = gross;

        if (gross <= 0) {
          allPlayersHaveScore = false;
          holePoints[player.id] = 0;
          holeCumulative[player.id] = cumulativeByPlayer[player.id]!;
          final played = holesPlayedByPlayer[player.id]!;
          final expected =
              targetQuotaByPlayer[player.id]! * (played / totalHoles);
          holePaceDelta[player.id] = cumulativeByPlayer[player.id]! - expected;
          continue;
        }

        final pts = calculateHolePoints(
          grossStrokes: gross,
          par: hole.par,
          scale: pointScale,
        );
        final diff = gross - hole.par;
        if (diff <= -2) {
          eaglesByPlayer[player.id] = eaglesByPlayer[player.id]! + 1;
        } else if (diff == -1) {
          birdiesByPlayer[player.id] = birdiesByPlayer[player.id]! + 1;
        } else if (diff == 0) {
          parsByPlayer[player.id] = parsByPlayer[player.id]! + 1;
        } else if (diff == 1) {
          bogeysByPlayer[player.id] = bogeysByPlayer[player.id]! + 1;
        } else {
          zerosByPlayer[player.id] = zerosByPlayer[player.id]! + 1;
        }

        cumulativeByPlayer[player.id] = cumulativeByPlayer[player.id]! + pts;
        holesPlayedByPlayer[player.id] = holesPlayedByPlayer[player.id]! + 1;

        holePoints[player.id] = pts;
        holeCumulative[player.id] = cumulativeByPlayer[player.id]!;

        final expectedAtHole =
            targetQuotaByPlayer[player.id]! *
            (holesPlayedByPlayer[player.id]! / totalHoles);
        holePaceDelta[player.id] =
            cumulativeByPlayer[player.id]! - expectedAtHole;
      }

      if (allPlayersHaveScore) {
        flightCompletedHoles++;
      }

      holeResults.add(
        HoleQuotaScore(
          holeNumber: hole.holeNumber,
          par: hole.par,
          strokeIndex: hole.strokeIndex,
          playerGrossScores: holeGross,
          playerPointsEarned: holePoints,
          playerCumulativePoints: holeCumulative,
          playerPaceDeltaAtHole: holePaceDelta,
          isPending: !allPlayersHaveScore,
        ),
      );
    }

    // Calculate pairwise zero-sum settlement based on current pace delta
    final paceDeltaByPlayer = <String, double>{};
    for (final player in players) {
      final played = holesPlayedByPlayer[player.id]!;
      final quota = targetQuotaByPlayer[player.id]!;
      final totalPts = cumulativeByPlayer[player.id]!;
      final expectedPace = quota * (played / totalHoles);
      paceDeltaByPlayer[player.id] = totalPts - expectedPace;
    }

    final totalPaceDeltaSum = paceDeltaByPlayer.values.fold<double>(
      0.0,
      (sum, d) => sum + d,
    );

    final standings = <PlayerQuotaStanding>[];
    for (final player in players) {
      final courseHcp =
          playerCourseHandicaps[player.id] ?? player.courseHandicap;
      final quota = targetQuotaByPlayer[player.id]!;
      final totalPts = cumulativeByPlayer[player.id]!;
      final played = holesPlayedByPlayer[player.id]!;
      final expectedPace = quota * (played / totalHoles);
      final paceDelta = paceDeltaByPlayer[player.id]!;
      final overallDeficit = totalPts - quota;
      final remainingNeeded = quota - totalPts;
      final projectedFinal = played > 0
          ? (totalPts / played) * totalHoles
          : 0.0;
      final projectedDelta = played > 0 ? projectedFinal - quota : 0.0;

      // Zero-sum purse: sum_j (delta_i - delta_j) * stakePerPoint
      final netPurse = players.length > 1
          ? ((paceDelta * players.length) - totalPaceDeltaSum) * stakePerPoint
          : 0.0;

      standings.add(
        PlayerQuotaStanding(
          playerId: player.id,
          playerName: player.name,
          handicapIndex: player.handicapIndex,
          courseHandicap: courseHcp,
          targetQuota: quota,
          totalPoints: totalPts,
          holesCompleted: played,
          expectedPointsAtCurrentPace: expectedPace,
          paceDelta: paceDelta,
          quotaDeficit: overallDeficit,
          pointsRemainingToQuota: remainingNeeded,
          projectedFinalPoints: projectedFinal,
          projectedQuotaDelta: projectedDelta,
          eaglesOrBetterCount: eaglesByPlayer[player.id]!,
          birdiesCount: birdiesByPlayer[player.id]!,
          parsCount: parsByPlayer[player.id]!,
          bogeysCount: bogeysByPlayer[player.id]!,
          zeroPointHolesCount: zerosByPlayer[player.id]!,
          netPurseBalance: netPurse,
        ),
      );
    }

    standings.sort((a, b) {
      final paceCmp = b.paceDelta.compareTo(a.paceDelta);
      if (paceCmp != 0) return paceCmp;
      return b.totalPoints.compareTo(a.totalPoints);
    });

    return StablefordQuotaResult(
      pointScale: pointScale,
      basis: basis,
      stakePerPoint: stakePerPoint,
      baseQuota: baseQuota,
      totalHolesCount: totalHoles,
      completedHolesCount: flightCompletedHoles,
      holeResults: holeResults,
      standings: standings,
    );
  }
}
