import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../data/models/club_model.dart';
import '../../data/repositories/pin_magnifier_repository.dart';
import '../../domain/entities/pin_magnifier_entity.dart';
import '../../domain/usecases/pin_magnifier_usecase.dart';
import '../rangefinder/rangefinder_controller.dart';

typedef HapticTriggerCallback = Future<void> Function(String pattern);

class PinMagnifierController extends ChangeNotifier {
  final PinMagnifierUseCase useCase;
  final PinMagnifierRepository repository;
  final RangefinderController rangefinderController;
  final HapticTriggerCallback? onHapticTrigger;

  MagnifierZoomLevel _zoomLevel = MagnifierZoomLevel.x2;
  ReticleStyle _reticleStyle = ReticleStyle.pinSeeker;
  PinTargetZone _targetZone = PinTargetZone.center;
  bool _slopeEnabled = true;
  bool _hapticsEnabled = true;
  double _offsetNorthMeters = 0.0;
  double _offsetEastMeters = 0.0;
  bool _explicitLockConfirmed = true;
  int _lockConfirmationCount = 0;
  String? _lastHapticEvent;
  bool _isSaving = false;
  List<PinSightingLog> _history = [];
  late PinMagnifierMeasurement _currentMeasurement;

  PinMagnifierController({
    required this.useCase,
    required this.repository,
    required this.rangefinderController,
    this.onHapticTrigger,
  }) {
    _recalculate();
  }

  MagnifierZoomLevel get zoomLevel => _zoomLevel;
  ReticleStyle get reticleStyle => _reticleStyle;
  PinTargetZone get targetZone => _targetZone;
  bool get slopeEnabled => _slopeEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  double get offsetNorthMeters => _offsetNorthMeters;
  double get offsetEastMeters => _offsetEastMeters;
  int get lockConfirmationCount => _lockConfirmationCount;
  String? get lastHapticEvent => _lastHapticEvent;
  bool get isSaving => _isSaving;
  String get unitSystem => rangefinderController.unitSystem;
  String get courseName => rangefinderController.course.name;
  List<PinSightingLog> get history => List.unmodifiable(_history);
  PinMagnifierMeasurement get currentMeasurement => _currentMeasurement;

  List<ClubModel> get _clubs => rangefinderController.availableClubs.isNotEmpty
      ? rangefinderController.availableClubs
      : ClubModel.default14Clubs;

  void syncFromRangefinder() {
    _recalculate();
    notifyListeners();
  }

  void _recalculate() {
    final hole = rangefinderController.currentHole;
    _currentMeasurement = useCase.evaluateSighting(
      hole: hole,
      originLocation: rangefinderController.targetLocation,
      zoomLevel: _zoomLevel,
      reticleStyle: _reticleStyle,
      targetZone: _targetZone,
      offsetNorthMeters: _offsetNorthMeters,
      offsetEastMeters: _offsetEastMeters,
      slopeEnabled: _slopeEnabled,
      clubs: _clubs,
      explicitLockConfirmed: _explicitLockConfirmed,
    );
  }

  Future<void> _triggerVibration(String pattern) async {
    if (!_hapticsEnabled) return;
    _lastHapticEvent = pattern;
    if (onHapticTrigger != null) {
      await onHapticTrigger!(pattern);
      return;
    }
    try {
      if (pattern == 'lock_double_pulse') {
        unawaited(HapticFeedback.heavyImpact().catchError((_) {}));
        unawaited(HapticFeedback.selectionClick().catchError((_) {}));
      } else {
        unawaited(HapticFeedback.selectionClick().catchError((_) {}));
      }
    } catch (_) {
      // Safe fallback when haptic channel is absent (e.g. desktop / unit tests)
    }
  }

  void setZoomLevel(MagnifierZoomLevel level) {
    if (_zoomLevel == level) return;
    _zoomLevel = level;
    _recalculate();
    _triggerVibration('zoom_${level.label}');
    notifyListeners();
  }

  void setReticleStyle(ReticleStyle style) {
    if (_reticleStyle == style) return;
    _reticleStyle = style;
    _recalculate();
    notifyListeners();
  }

  void toggleSlopeMode() {
    _slopeEnabled = !_slopeEnabled;
    _recalculate();
    notifyListeners();
  }

  void toggleHaptics() {
    _hapticsEnabled = !_hapticsEnabled;
    notifyListeners();
  }

  Future<void> selectTargetZone(PinTargetZone zone) async {
    final hole = rangefinderController.currentHole;
    _targetZone = zone;

    final targetCoord = switch (zone) {
      PinTargetZone.front => hole.frontPinLocation,
      PinTargetZone.back => hole.backPinLocation,
      PinTargetZone.center => hole.greenLocation,
      PinTargetZone.custom => null,
    };

    if (targetCoord != null) {
      final (north, east) = useCase.computeOffsetFromCenter(
        greenCenter: hole.greenLocation,
        targetPoint: targetCoord,
      );
      _offsetNorthMeters = north;
      _offsetEastMeters = east;
      _explicitLockConfirmed = true;
      _lockConfirmationCount++;
      _recalculate();
      await _triggerVibration('lock_double_pulse');
    } else {
      _explicitLockConfirmed = false;
      _recalculate();
    }
    notifyListeners();
  }

  /// Moves the reticle in meters, automatically scaled inversely by optical zoom level.
  void nudgeReticle({
    required double northStepMeters,
    required double eastStepMeters,
  }) {
    final scale = 1.0 / _zoomLevel.multiplier;
    final prevStatus = _currentMeasurement.status;
    _offsetNorthMeters = useCase.clampOffset(
      _offsetNorthMeters + (northStepMeters * scale),
    );
    _offsetEastMeters = useCase.clampOffset(
      _offsetEastMeters + (eastStepMeters * scale),
    );
    _targetZone = PinTargetZone.custom;
    _explicitLockConfirmed = false;
    _recalculate();

    if (prevStatus != PinSeekerStatus.locked &&
        _currentMeasurement.status == PinSeekerStatus.locked) {
      _lockConfirmationCount++;
      _triggerVibration('lock_double_pulse');
    }
    notifyListeners();
  }

  /// Applies drag delta from the optical lens gesture (panning the green under crosshair).
  void panViewportMeters({
    required double deltaNorthMeters,
    required double deltaEastMeters,
  }) {
    final prevStatus = _currentMeasurement.status;
    _offsetNorthMeters = useCase.clampOffset(
      _offsetNorthMeters + deltaNorthMeters,
    );
    _offsetEastMeters = useCase.clampOffset(
      _offsetEastMeters + deltaEastMeters,
    );
    _targetZone = PinTargetZone.custom;
    _explicitLockConfirmed = false;
    _recalculate();

    if (prevStatus != PinSeekerStatus.locked &&
        _currentMeasurement.status == PinSeekerStatus.locked) {
      _lockConfirmationCount++;
      _triggerVibration('lock_double_pulse');
    }
    notifyListeners();
  }

  Future<void> resetReticle() async {
    await selectTargetZone(PinTargetZone.center);
  }

  Future<PinSightingLog> confirmPinLockAndLog() async {
    _explicitLockConfirmed = true;
    _lockConfirmationCount++;
    _isSaving = true;
    _recalculate();
    notifyListeners();

    try {
      await _triggerVibration('lock_double_pulse');
      final log = await repository.saveSighting(
        courseName: courseName,
        measurement: _currentMeasurement,
      );
      _history = [
        log,
        ..._history.where((e) => e.id != log.id),
      ].take(30).toList();
      return log;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> loadHistory() async {
    _history = await repository.getRecentSightings();
    notifyListeners();
  }

  Future<void> clearHistory() async {
    await repository.clearSightings();
    _history = [];
    notifyListeners();
  }
}
