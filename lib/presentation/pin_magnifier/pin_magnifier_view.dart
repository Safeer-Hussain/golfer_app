import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../core/utils/app_feedback.dart';
import '../../domain/entities/pin_magnifier_entity.dart';
import 'pin_magnifier_controller.dart';
import 'widgets/magnifier_viewport.dart';
import 'widgets/pin_controls_bar.dart';
import 'widgets/pin_history_modal.dart';
import 'widgets/pin_telemetry_panel.dart';

class PinMagnifierView extends StatefulWidget {
  const PinMagnifierView({super.key});

  @override
  State<PinMagnifierView> createState() => _PinMagnifierViewState();
}

class _PinMagnifierViewState extends State<PinMagnifierView> {
  late final PinMagnifierController _controller;
  final ScrollController _portraitScrollController = ScrollController();
  final ScrollController _landscapeRightScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = sl<PinMagnifierController>();
    _controller.syncFromRangefinder();
  }

  @override
  void dispose() {
    _portraitScrollController.dispose();
    _landscapeRightScrollController.dispose();
    super.dispose();
  }

  Future<void> _confirmLock(BuildContext context) async {
    final log = await _controller.confirmPinLockAndLog();
    if (context.mounted) {
      AppFeedback.showSuccess(
        context,
        'Pin Locked (${log.zoomLabel}): ${log.summaryText}',
      );
    }
  }

  Future<void> _openHistory(BuildContext context) async {
    await _controller.loadHistory();
    if (!context.mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => PinHistoryModal(
        logs: _controller.history,
        onClear: () async {
          await _controller.clearHistory();
          if (ctx.mounted) {
            Navigator.of(ctx).pop();
            AppFeedback.showInfo(context, 'Pin sighting history cleared');
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final measurement = _controller.currentMeasurement;
        final hole = _controller.rangefinderController.currentHole;
        final (frontNorth, frontEast) = _controller.useCase
            .computeOffsetFromCenter(
              greenCenter: hole.greenLocation,
              targetPoint: hole.frontPinLocation,
            );
        final (backNorth, backEast) = _controller.useCase
            .computeOffsetFromCenter(
              greenCenter: hole.greenLocation,
              targetPoint: hole.backPinLocation,
            );

        final viewport = MagnifierViewport(
          measurement: measurement,
          unitSystem: _controller.unitSystem,
          frontPinNorthMeters: frontNorth,
          frontPinEastMeters: frontEast,
          backPinNorthMeters: backNorth,
          backPinEastMeters: backEast,
          height: isLandscape ? double.infinity : 250,
          onPan: (dn, de) => _controller.panViewportMeters(
            deltaNorthMeters: dn,
            deltaEastMeters: de,
          ),
          onDoubleTapLock: () => _confirmLock(context),
        );

        final telemetry = PinTelemetryPanel(
          measurement: measurement,
          unitSystem: _controller.unitSystem,
          lockConfirmationCount: _controller.lockConfirmationCount,
          onSelectZone: (zone) async {
            await _controller.selectTargetZone(zone);
            if (context.mounted && zone != PinTargetZone.custom) {
              AppFeedback.showInfo(
                context,
                'Locked onto ${zone.fullLabel} with haptic confirmation',
              );
            }
          },
        );

        final controls = PinControlsBar(
          zoomLevel: _controller.zoomLevel,
          reticleStyle: _controller.reticleStyle,
          slopeEnabled: _controller.slopeEnabled,
          hapticsEnabled: _controller.hapticsEnabled,
          onZoomChanged: _controller.setZoomLevel,
          onReticleChanged: _controller.setReticleStyle,
          onNudge: (n, e) =>
              _controller.nudgeReticle(northStepMeters: n, eastStepMeters: e),
          onResetCenter: () async {
            await _controller.resetReticle();
            if (context.mounted) {
              AppFeedback.showInfo(context, 'Reticle centered on flagstick');
            }
          },
          onToggleSlope: _controller.toggleSlopeMode,
          onToggleHaptics: _controller.toggleHaptics,
        );

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            title: const Text('Target Pin Magnifier'),
            toolbarHeight: isLandscape ? 42 : kToolbarHeight,
            actions: [
              IconButton(
                tooltip: 'Toggle Slope Mode',
                icon: Icon(
                  _controller.slopeEnabled
                      ? Icons.terrain_rounded
                      : Icons.gavel_rounded,
                ),
                onPressed: () {
                  _controller.toggleSlopeMode();
                  AppFeedback.showInfo(
                    context,
                    _controller.slopeEnabled
                        ? 'Slope compensation active'
                        : 'Tournament legal mode enabled (slope off)',
                  );
                },
              ),
              IconButton(
                tooltip: 'Sighting History',
                icon: const Icon(Icons.history_rounded),
                onPressed: () => _openHistory(context),
              ),
            ],
          ),
          body: isLandscape
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 12),
                        child: viewport,
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      color: colorScheme.outlineVariant,
                    ),
                    Expanded(
                      flex: 6,
                      child: SingleChildScrollView(
                        controller: _landscapeRightScrollController,
                        padding: const EdgeInsets.fromLTRB(10, 8, 14, 80),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            telemetry,
                            const SizedBox(height: 10),
                            controls,
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : SingleChildScrollView(
                  controller: _portraitScrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      viewport,
                      const SizedBox(height: 12),
                      telemetry,
                      const SizedBox(height: 12),
                      controls,
                    ],
                  ),
                ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'fab_pin_magnifier_lock',
            onPressed: _controller.isSaving
                ? null
                : () => _confirmLock(context),
            icon: const Icon(Icons.gps_fixed_rounded, size: 18),
            label: const Text('LOCK PIN'),
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
          ),
        );
      },
    );
  }
}
