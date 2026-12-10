import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golfer_app/core/di/service_locator.dart';
import 'package:golfer_app/core/storage/database_helper.dart';
import 'package:golfer_app/presentation/stableford_quota/stableford_quota_controller.dart';
import 'package:golfer_app/presentation/stableford_quota/stableford_quota_view.dart';
import 'package:golfer_app/presentation/stableford_quota/widgets/quota_cockpit_card.dart';
import 'package:golfer_app/presentation/stableford_quota/widgets/quota_history_modal.dart';
import 'package:golfer_app/presentation/stableford_quota/widgets/quota_hole_matrix.dart';
import 'package:golfer_app/presentation/stableford_quota/widgets/quota_leaderboard_card.dart';
import 'package:golfer_app/presentation/stableford_quota/widgets/quota_rules_modal.dart';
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
    // Ensure initial DB creation and background controller reads complete cleanly before FakeAsync widget frames
    await DatabaseHelper.instance.database;
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });

  group('StablefordQuotaView Widget Tests', () {
    testWidgets(
      'renders all Stableford Quota components in portrait mode (Light & Dark parity)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        // Light mode verification
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(useMaterial3: true),
            home: const StablefordQuotaView(),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Stableford Quota Engine'), findsOneWidget);
        expect(find.byType(QuotaCockpitCard), findsOneWidget);
        expect(find.byType(QuotaLeaderboardCard), findsOneWidget);
        expect(find.byType(QuotaHoleMatrix), findsOneWidget);
        expect(find.text('LOG QUOTA PACE'), findsOneWidget);

        // Dark mode parity verification
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const StablefordQuotaView(),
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

      await tester.pumpWidget(const MaterialApp(home: StablefordQuotaView()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(QuotaCockpitCard), findsOneWidget);
      expect(find.byType(QuotaLeaderboardCard), findsOneWidget);
      expect(find.byType(QuotaHoleMatrix), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    });

    testWidgets(
      'switches scoring scale, calculation basis, and round stage cut-off',
      (tester) async {
        tester.view.physicalSize = const Size(400, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: StablefordQuotaView()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Chicago Bonus'));
        await tester.pumpAndSettle();
        expect(find.text('Chicago Bonus'), findsWidgets);

        await tester.tap(find.text('Course'));
        await tester.pumpAndSettle();

        final final18Chip = find.text('Final 18H');
        await tester.ensureVisible(final18Chip);
        await tester.pumpAndSettle();
        await tester.tap(final18Chip);
        await tester.pumpAndSettle();
        expect(find.text('Thru 18 / 18 H'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'tapping help icon opens QuotaRulesModal sheet and closes cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: StablefordQuotaView()));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Quota Format Rules'));
        await tester.pumpAndSettle();

        expect(find.byType(QuotaRulesModal), findsOneWidget);
        expect(find.text('Stableford Quota Rules & Format'), findsOneWidget);

        await tester.tap(find.text('GOT IT'));
        await tester.pumpAndSettle();

        expect(find.byType(QuotaRulesModal), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'tapping LOG QUOTA PACE and history icon displays feedback and modal cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(const MaterialApp(home: StablefordQuotaView()));
        await tester.pumpAndSettle();

        final fab = find.byType(FloatingActionButton);
        expect(fab, findsOneWidget);
        await tester.tap(fab);
        await tester.runAsync(() async {
          final controller = sl<StablefordQuotaController>();
          var elapsed = 0;
          while (controller.isSaving && elapsed < 3000) {
            await Future<void>.delayed(const Duration(milliseconds: 25));
            elapsed += 25;
          }
        });
        await tester.pump();

        expect(find.byType(SnackBar), findsOneWidget);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Quota Snapshot History'));
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 200));
        });
        await tester.pumpAndSettle();

        expect(find.byType(QuotaHistoryModal), findsOneWidget);
        expect(find.text('Quota Round Snapshots'), findsOneWidget);

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );
  });
}
