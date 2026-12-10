import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golfer_app/core/constants/golf_courses.dart';
import 'package:golfer_app/core/di/service_locator.dart';
import 'package:golfer_app/core/storage/database_helper.dart';
import 'package:golfer_app/data/models/player_model.dart';
import 'package:golfer_app/data/repositories/stableford_quota_repository.dart';
import 'package:golfer_app/domain/entities/stableford_quota_entity.dart';
import 'package:golfer_app/domain/usecases/stableford_quota_usecase.dart';
import 'package:golfer_app/presentation/stableford_quota/stableford_quota_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late StablefordQuotaUseCase useCase;
  final holes = GolfCourses.lahoreGarrison.holes;

  const players = [
    PlayerModel(
      id: 'p1',
      name: 'Safeer Hussain',
      handicapIndex: 4.2, // rounded = 4 => Quota 32
      avatarAsset: 'assets/images/avatar_safeer.png',
      teeBox: 'Black',
      courseHandicap: 5, // => Quota 31 when Course Handicap basis
    ),
    PlayerModel(
      id: 'p2',
      name: 'Hamza Khan',
      handicapIndex: 10.0, // rounded = 10 => Quota 26
      avatarAsset: 'assets/images/avatar_player2.png',
      teeBox: 'Blue',
      courseHandicap: 11,
    ),
    PlayerModel(
      id: 'p3',
      name: 'Bilal Tariq',
      handicapIndex: 18.0, // rounded = 18 => Quota 18
      avatarAsset: 'assets/images/avatar_player3.png',
      teeBox: 'White',
      courseHandicap: 20,
    ),
    PlayerModel(
      id: 'p4',
      name: 'Plus Scratch',
      handicapIndex: -2.0, // plus-2 => Quota 38
      avatarAsset: 'assets/images/avatar_player4.png',
      teeBox: 'Black',
      courseHandicap: -2,
    ),
  ];

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity'),
          (MethodCall methodCall) async {
            if (methodCall.method == 'check') {
              return ['wifi'];
            }
            return null;
          },
        );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await setupServiceLocator();
  });

  group('StablefordQuotaUseCase Tests', () {
    setUp(() {
      useCase = StablefordQuotaUseCase();
    });

    test('computes target quota as 36 minus handicap index by default', () {
      expect(
        useCase.calculateTargetQuota(handicapIndex: 4.2, courseHandicap: 5),
        equals(32),
      );
      expect(
        useCase.calculateTargetQuota(handicapIndex: 10.0, courseHandicap: 11),
        equals(26),
      );
      expect(
        useCase.calculateTargetQuota(handicapIndex: 18.0, courseHandicap: 20),
        equals(18),
      );
      expect(
        useCase.calculateTargetQuota(handicapIndex: -2.0, courseHandicap: -2),
        equals(38),
      );
    });

    test('supports Course Handicap basis when toggled', () {
      expect(
        useCase.calculateTargetQuota(
          handicapIndex: 4.2,
          courseHandicap: 5,
          basis: QuotaCalculationBasis.courseHandicap,
        ),
        equals(31),
      );
    });

    test('computes standard Stableford vs Chicago Bonus hole points', () {
      // Par 4 hole:
      expect(useCase.calculateHolePoints(grossStrokes: 0, par: 4), equals(0));
      expect(useCase.calculateHolePoints(grossStrokes: 6, par: 4), equals(0));
      expect(useCase.calculateHolePoints(grossStrokes: 5, par: 4), equals(1));
      expect(useCase.calculateHolePoints(grossStrokes: 4, par: 4), equals(2));
      expect(useCase.calculateHolePoints(grossStrokes: 3, par: 4), equals(3));
      expect(useCase.calculateHolePoints(grossStrokes: 2, par: 4), equals(4));
      expect(useCase.calculateHolePoints(grossStrokes: 1, par: 4), equals(5));

      // Chicago Bonus scale favors birdies/eagles
      expect(
        useCase.calculateHolePoints(
          grossStrokes: 3,
          par: 4,
          scale: StablefordPointScale.chicagoBonus,
        ),
        equals(4),
      );
      expect(
        useCase.calculateHolePoints(
          grossStrokes: 2,
          par: 4,
          scale: StablefordPointScale.chicagoBonus,
        ),
        equals(8),
      );
      expect(
        useCase.calculateHolePoints(
          grossStrokes: 1,
          par: 4,
          scale: StablefordPointScale.chicagoBonus,
        ),
        equals(12),
      );
    });

    test(
      'tracks mid-round real-time +/- pace delta and overall quota deficit',
      () {
        // Play 9 holes out of 18 (holes 10..18 are 0 / pending)
        final p1Scores = List<int>.generate(
          18,
          (i) => i < 9
              ? (holes[i].par - (i == 0 ? 1 : 0))
              : 0, // 1 birdie + 8 pars = 19 pts
        );
        final p2Scores = List<int>.generate(
          18,
          (i) => i < 9 ? holes[i].par + 2 : 0, // all double bogeys = 0 pts
        );

        final result = useCase.evaluateFlightQuota(
          holes: holes,
          players: [players[0], players[1]],
          playerScores: {'p1': p1Scores, 'p2': p2Scores},
          playerCourseHandicaps: const {'p1': 5, 'p2': 11},
          stakePerPoint: 2.0,
        );

        expect(result.completedHolesCount, equals(9));
        expect(result.holeResults.where((h) => h.isPending).length, equals(9));

        final p1 = result.standings.firstWhere((s) => s.playerId == 'p1');
        final p2 = result.standings.firstWhere((s) => s.playerId == 'p2');

        // p1 Quota = 32. Expected at 9/18 = 16.0. Scored 19 => paceDelta = +3.0
        expect(p1.targetQuota, equals(32));
        expect(p1.totalPoints, equals(19));
        expect(p1.expectedPointsAtCurrentPace, closeTo(16.0, 0.01));
        expect(p1.paceDelta, closeTo(3.0, 0.01));
        expect(p1.quotaDeficit, equals(-13));
        expect(p1.pointsRemainingToQuota, equals(13));
        expect(p1.isAheadOfPace, isTrue);

        // p2 Quota = 26. Expected at 9/18 = 13.0. Scored 0 => paceDelta = -13.0
        expect(p2.targetQuota, equals(26));
        expect(p2.totalPoints, equals(0));
        expect(p2.paceDelta, closeTo(-13.0, 0.01));
        expect(p2.isAheadOfPace, isFalse);

        // Leaderboard ranks p1 above p2
        expect(result.leader?.playerId, equals('p1'));

        // Pairwise settlement purse is strictly zero-sum
        final totalPurse = result.standings.fold<double>(
          0.0,
          (sum, s) => sum + s.netPurseBalance,
        );
        expect(totalPurse, closeTo(0.0, 0.001));
      },
    );

    test('evaluates full 18-hole flight with quota cleared status and zero-sum balance', () {
      final scores = <String, List<int>>{
        for (final p in players)
          p.id: List<int>.generate(
            18,
            (i) => holes[i].par - (p.id == 'p1' && i < 4 ? 1 : 0),
          ),
      };

      final result = useCase.evaluateFlightQuota(
        holes: holes,
        players: players,
        playerScores: scores,
        playerCourseHandicaps: const {'p1': 5, 'p2': 11, 'p3': 20, 'p4': -2},
        stakePerPoint: 5.0,
      );

      expect(result.completedHolesCount, equals(18));

      final p3 = result.standings.firstWhere((s) => s.playerId == 'p3');
      // p3 shot all pars (36 pts) against quota 18 => cleared quota with +18!
      expect(p3.targetQuota, equals(18));
      expect(p3.totalPoints, equals(36));
      expect(p3.hasClearedQuota, isTrue);
      expect(p3.quotaDeficit, equals(18));

      final purseSum = result.standings.fold<double>(
        0.0,
        (sum, s) => sum + s.netPurseBalance,
      );
      expect(purseSum, closeTo(0.0, 0.001));
    });
  });

  group('StablefordQuotaController & Repository Tests', () {
    test('controller initializes, switches scales/basis, updates scores, and persists SQLite snapshots', () async {
      final controller = sl<StablefordQuotaController>();
      expect(controller.players.length, greaterThanOrEqualTo(2));
      expect(controller.pointScale, equals(StablefordPointScale.standard));
      expect(controller.basis, equals(QuotaCalculationBasis.handicapIndex));
      expect(controller.throughHole, equals(12));

      controller.setPointScale(StablefordPointScale.chicagoBonus);
      expect(controller.pointScale, equals(StablefordPointScale.chicagoBonus));

      controller.setBasis(QuotaCalculationBasis.courseHandicap);
      expect(controller.basis, equals(QuotaCalculationBasis.courseHandicap));

      controller.setThroughHole(18);
      expect(controller.throughHole, equals(18));
      expect(controller.gameResult.completedHolesCount, equals(18));

      final firstPlayerId = controller.players.first.id;
      controller.updateSimulatedScore(firstPlayerId, 0, holes[0].par - 2);
      expect(controller.useSimulatedScores, isTrue);

      final saved = await controller.saveSnapshot();
      expect(saved.holesCompleted, equals(18));
      expect(controller.snapshots, isNotEmpty);

      final repo = sl<StablefordQuotaRepository>();
      final loaded = await repo.getRecentSnapshots();
      expect(loaded, isNotEmpty);

      await controller.clearSnapshots();
      expect(controller.snapshots, isEmpty);
      await DatabaseHelper.resetForTesting();
    });
  });
}
