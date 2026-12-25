import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golfer_app/core/constants/golf_courses.dart';
import 'package:golfer_app/core/di/service_locator.dart';
import 'package:golfer_app/core/storage/database_helper.dart';
import 'package:golfer_app/data/models/club_model.dart';
import 'package:golfer_app/data/repositories/pin_magnifier_repository.dart';
import 'package:golfer_app/domain/entities/pin_magnifier_entity.dart';
import 'package:golfer_app/domain/usecases/pin_magnifier_usecase.dart';
import 'package:golfer_app/presentation/pin_magnifier/pin_magnifier_controller.dart';
import 'package:golfer_app/presentation/rangefinder/rangefinder_controller.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PinMagnifierUseCase useCase;
  final hole = GolfCourses.lahoreGarrison.holes.first;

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
    useCase = PinMagnifierUseCase();
  });

  group('PinMagnifierUseCase Unit Tests', () {
    test('locks cleanly onto center pin with high confidence at 2x/4x', () {
      final m2 = useCase.evaluateSighting(
        hole: hole,
        originLocation: hole.targetLocation,
        zoomLevel: MagnifierZoomLevel.x2,
        reticleStyle: ReticleStyle.pinSeeker,
        targetZone: PinTargetZone.center,
        offsetNorthMeters: 0.0,
        offsetEastMeters: 0.0,
        slopeEnabled: true,
        clubs: ClubModel.default14Clubs,
        explicitLockConfirmed: false,
      );

      final m4 = useCase.evaluateSighting(
        hole: hole,
        originLocation: hole.targetLocation,
        zoomLevel: MagnifierZoomLevel.x4,
        reticleStyle: ReticleStyle.pinSeeker,
        targetZone: PinTargetZone.center,
        offsetNorthMeters: 0.0,
        offsetEastMeters: 0.0,
        slopeEnabled: true,
        clubs: ClubModel.default14Clubs,
        explicitLockConfirmed: false,
      );

      expect(m2.status, equals(PinSeekerStatus.locked));
      expect(m2.isLocked, isTrue);
      expect(m2.confidencePercent, greaterThanOrEqualTo(90));
      expect(m4.confidencePercent, greaterThanOrEqualTo(m2.confidencePercent));
      expect(m2.rawDistanceYards, greaterThan(0));
      expect(m2.playsLikeDistanceYards, greaterThan(0));
      expect(m2.recommendedClubName, isNotEmpty);
    });

    test(
      'transitions from locked to acquiring to scanning as reticle moves away',
      () {
        final acquiring = useCase.evaluateSighting(
          hole: hole,
          originLocation: hole.targetLocation,
          zoomLevel: MagnifierZoomLevel.x2,
          reticleStyle: ReticleStyle.pinSeeker,
          targetZone: PinTargetZone.center,
          offsetNorthMeters: 7.5,
          offsetEastMeters: 0.0,
          slopeEnabled: true,
          clubs: ClubModel.default14Clubs,
          explicitLockConfirmed: false,
        );
        expect(acquiring.status, equals(PinSeekerStatus.acquiring));
        expect(acquiring.isLocked, isFalse);

        final scanning = useCase.evaluateSighting(
          hole: hole,
          originLocation: hole.targetLocation,
          zoomLevel: MagnifierZoomLevel.x2,
          reticleStyle: ReticleStyle.pinSeeker,
          targetZone: PinTargetZone.center,
          offsetNorthMeters: 18.0,
          offsetEastMeters: 14.0,
          slopeEnabled: true,
          clubs: ClubModel.default14Clubs,
          explicitLockConfirmed: false,
        );
        expect(scanning.status, equals(PinSeekerStatus.scanning));
        expect(
          scanning.confidencePercent,
          lessThan(acquiring.confidencePercent),
        );
      },
    );

    test('disabling slope mode removes elevation and wind adjustments', () {
      final slopeOn = useCase.evaluateSighting(
        hole: hole,
        originLocation: hole.targetLocation,
        zoomLevel: MagnifierZoomLevel.x2,
        reticleStyle: ReticleStyle.crosshair,
        targetZone: PinTargetZone.center,
        offsetNorthMeters: 0.0,
        offsetEastMeters: 0.0,
        slopeEnabled: true,
        clubs: ClubModel.default14Clubs,
        explicitLockConfirmed: true,
      );

      final slopeOff = useCase.evaluateSighting(
        hole: hole,
        originLocation: hole.targetLocation,
        zoomLevel: MagnifierZoomLevel.x2,
        reticleStyle: ReticleStyle.crosshair,
        targetZone: PinTargetZone.center,
        offsetNorthMeters: 0.0,
        offsetEastMeters: 0.0,
        slopeEnabled: false,
        clubs: ClubModel.default14Clubs,
        explicitLockConfirmed: true,
      );

      expect(slopeOn.totalAdjustmentYards, isNot(equals(0)));
      expect(slopeOff.slopeAdjustmentYards, equals(0));
      expect(slopeOff.windAdjustmentYards, equals(0));
      expect(
        slopeOff.effectiveDistanceYards,
        equals(slopeOff.rawDistanceYards),
      );
    });

    test(
      'computes coordinate round-trip offsets and cardinal bearings accurately',
      () {
        final shifted = useCase.computeReticleCoordinate(
          greenCenter: hole.greenLocation,
          offsetNorthMeters: 10.0,
          offsetEastMeters: -5.0,
        );
        final (north, east) = useCase.computeOffsetFromCenter(
          greenCenter: hole.greenLocation,
          targetPoint: shifted,
        );
        expect(north, closeTo(10.0, 0.05));
        expect(east, closeTo(-5.0, 0.05));

        final northBearing = useCase.calculateBearingDegrees(
          const LatLng(31.5000, 74.3000),
          const LatLng(31.5010, 74.3000),
        );
        expect(northBearing, closeTo(0.0, 0.5));
        expect(PinMagnifierUseCase.bearingToCompass(northBearing), equals('N'));

        final eastBearing = useCase.calculateBearingDegrees(
          const LatLng(31.5000, 74.3000),
          const LatLng(31.5000, 74.3010),
        );
        expect(eastBearing, closeTo(90.0, 0.5));
        expect(PinMagnifierUseCase.bearingToCompass(eastBearing), equals('E'));
      },
    );

    test(
      'recommends putter at short distance and iron/wood for longer yardage',
      () {
        expect(
          useCase.recommendClub(
            effectiveYards: 12,
            clubs: ClubModel.default14Clubs,
          ),
          equals('Putter'),
        );
        expect(
          useCase.recommendClub(
            effectiveYards: 155,
            clubs: ClubModel.default14Clubs,
          ),
          isNot(equals('Putter')),
        );
      },
    );
  });

  group('PinMagnifierController & Vibration Confirmation Tests', () {
    test('scales micro-nudge inversely with zoom and triggers haptic lock confirmation', () async {
      final hapticEvents = <String>[];
      final controller = PinMagnifierController(
        useCase: useCase,
        repository: sl<PinMagnifierRepository>(),
        rangefinderController: sl<RangefinderController>(),
        onHapticTrigger: (pattern) async {
          hapticEvents.add(pattern);
        },
      );

      expect(controller.zoomLevel, equals(MagnifierZoomLevel.x2));

      controller.nudgeReticle(northStepMeters: 4.0, eastStepMeters: 0.0);
      expect(controller.offsetNorthMeters, closeTo(2.0, 0.01));

      controller.setZoomLevel(MagnifierZoomLevel.x4);
      expect(hapticEvents.last, equals('zoom_4x'));

      controller.nudgeReticle(northStepMeters: 4.0, eastStepMeters: 0.0);
      // At 4x zoom, 4.0m input step moves only 1.0m for ultra-fine precision
      expect(controller.offsetNorthMeters, closeTo(3.0, 0.01));

      controller.setReticleStyle(ReticleStyle.brackets);
      expect(controller.reticleStyle, equals(ReticleStyle.brackets));

      await controller.selectTargetZone(PinTargetZone.back);
      expect(controller.targetZone, equals(PinTargetZone.back));
      expect(controller.currentMeasurement.isLocked, isTrue);
      expect(hapticEvents.last, equals('lock_double_pulse'));
      expect(controller.lockConfirmationCount, greaterThanOrEqualTo(1));

      // Disabling haptics suppresses subsequent vibration events
      final countBeforeMute = hapticEvents.length;
      controller.toggleHaptics();
      expect(controller.hapticsEnabled, isFalse);
      await controller.confirmPinLockAndLog();
      expect(hapticEvents.length, equals(countBeforeMute));
      expect(controller.history, isNotEmpty);

      final loaded = await sl<PinMagnifierRepository>().getRecentSightings();
      expect(loaded, isNotEmpty);

      await controller.clearHistory();
      expect(controller.history, isEmpty);
      await DatabaseHelper.resetForTesting();
    });
  });
}
