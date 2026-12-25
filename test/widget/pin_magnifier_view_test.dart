import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golfer_app/core/di/service_locator.dart';
import 'package:golfer_app/core/storage/database_helper.dart';
import 'package:golfer_app/presentation/pin_magnifier/pin_magnifier_controller.dart';
import 'package:golfer_app/presentation/pin_magnifier/pin_magnifier_view.dart';
import 'package:golfer_app/presentation/pin_magnifier/widgets/magnifier_viewport.dart';
import 'package:golfer_app/presentation/pin_magnifier/widgets/pin_controls_bar.dart';
import 'package:golfer_app/presentation/pin_magnifier/widgets/pin_history_modal.dart';
import 'package:golfer_app/presentation/pin_magnifier/widgets/pin_telemetry_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
    await DatabaseHelper.instance.database;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });

  group('PinMagnifierView Widget Tests', () {
    testWidgets(
      'renders all magnifier components in portrait mode (Light & Dark parity)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: const PinMagnifierView(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Target Pin Magnifier'), findsOneWidget);
        expect(find.byType(MagnifierViewport), findsOneWidget);
        expect(find.byType(PinTelemetryPanel), findsOneWidget);
        expect(find.byType(PinControlsBar), findsOneWidget);
        expect(find.text('LOCK PIN'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const PinMagnifierView(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets('renders without overflow in 800x360 landscape viewport', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: PinMagnifierView()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(MagnifierViewport), findsOneWidget);
      expect(find.byType(PinTelemetryPanel), findsOneWidget);
      expect(find.byType(PinControlsBar), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets(
      'switches zoom levels (2x -> 4x), reticle style, and slope mode',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: PinMagnifierView()));
        await tester.pumpAndSettle();

        final x4Btn = find.text('4x');
        await tester.ensureVisible(x4Btn);
        await tester.pumpAndSettle();
        await tester.tap(x4Btn);
        await tester.pumpAndSettle();
        expect(find.text('Step 0.5m at 4x'), findsOneWidget);

        final bracketsChip = find.text('Brackets');
        await tester.ensureVisible(bracketsChip);
        await tester.pumpAndSettle();
        await tester.tap(bracketsChip);
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Toggle Slope Mode'));
        await tester.pumpAndSettle();
        expect(find.text('TOUR LEGAL'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'locks pin via FAB with feedback toast and displays log in history modal',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: PinMagnifierView()));
        await tester.pumpAndSettle();

        final fab = find.byType(FloatingActionButton);
        expect(fab, findsOneWidget);
        await tester.tap(fab);
        await tester.runAsync(() async {
          final controller = sl<PinMagnifierController>();
          var elapsed = 0;
          while ((controller.isSaving || controller.history.isEmpty) &&
              elapsed < 3000) {
            await Future<void>.delayed(const Duration(milliseconds: 25));
            elapsed += 25;
          }
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(sl<PinMagnifierController>().history, isNotEmpty);
        expect(find.byType(SnackBar), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Sighting History'));
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 150));
        });
        await tester.pumpAndSettle();

        expect(find.byType(PinHistoryModal), findsOneWidget);
        expect(find.text('Locked Pin Sighting History'), findsOneWidget);

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  });
}
