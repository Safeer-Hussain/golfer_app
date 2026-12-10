import 'package:flutter/material.dart';

import '../../data/models/player_model.dart';
import '../../data/repositories/stableford_quota_repository.dart';
import '../../domain/entities/course_entity.dart';
import '../../domain/entities/stableford_quota_entity.dart';
import '../../domain/usecases/stableford_quota_usecase.dart';
import '../scorecard/scorecard_controller.dart';

class StablefordQuotaController extends ChangeNotifier {
  final StablefordQuotaUseCase useCase;
  final StablefordQuotaRepository repository;
  final ScorecardController scorecardController;

  StablefordPointScale _pointScale = StablefordPointScale.standard;
  QuotaCalculationBasis _basis = QuotaCalculationBasis.handicapIndex;
  double _stakePerPoint = 2.0;
  int _throughHole = 12;
  bool _useSimulatedScores = false;
  bool _isSaving = false;
  List<StablefordQuotaSnapshot> _snapshots = [];

  late CourseEntity _course;
  late List<PlayerModel> _players;
  late Map<String, List<int>> _simulatedScores;

  StablefordQuotaController({
    required this.useCase,
    required this.repository,
    required this.scorecardController,
  }) {
    _course = scorecardController.course;
    _players = _resolveFlightPlayers();
    _seedSimulatedScores();
  }

  StablefordPointScale get pointScale => _pointScale;
  QuotaCalculationBasis get basis => _basis;
  double get stakePerPoint => _stakePerPoint;
  int get throughHole => _throughHole;
  bool get useSimulatedScores => _useSimulatedScores;
  bool get isSaving => _isSaving;
  CourseEntity get course => _course;
  List<PlayerModel> get players => _players;
  List<StablefordQuotaSnapshot> get snapshots => List.unmodifiable(_snapshots);

  List<PlayerModel> _resolveFlightPlayers() {
    final active = scorecardController.players;
    if (active.length >= 2) return active;

    return const [
      PlayerModel(
        id: 'p1',
        name: 'Safeer Hussain',
        handicapIndex: 4.2,
        avatarAsset: 'assets/images/avatar_safeer.png',
        teeBox: 'Black',
        courseHandicap: 5,
      ),
      PlayerModel(
        id: 'p2',
        name: 'Hamza Khan',
        handicapIndex: 8.6,
        avatarAsset: 'assets/images/avatar_player2.png',
        teeBox: 'Blue',
        courseHandicap: 10,
      ),
      PlayerModel(
        id: 'p3',
        name: 'Bilal Tariq',
        handicapIndex: 12.4,
        avatarAsset: 'assets/images/avatar_player3.png',
        teeBox: 'Blue',
        courseHandicap: 14,
      ),
      PlayerModel(
        id: 'p4',
        name: 'Usman Malik',
        handicapIndex: 16.8,
        avatarAsset: 'assets/images/avatar_player4.png',
        teeBox: 'White',
        courseHandicap: 19,
      ),
    ];
  }

  void _seedSimulatedScores() {
    const templates = [
      [4, 5, 3, 4, 4, 3, 5, 4, 4, 4, 5, 3, 4, 4, 3, 5, 4, 4],
      [4, 5, 4, 5, 4, 4, 5, 4, 5, 4, 6, 3, 4, 5, 3, 5, 5, 5],
      [5, 6, 4, 5, 5, 3, 6, 5, 5, 5, 6, 4, 5, 5, 4, 6, 5, 5],
      [5, 6, 4, 6, 5, 4, 6, 5, 6, 5, 7, 4, 5, 6, 4, 6, 5, 6],
    ];
    _simulatedScores = {};
    for (var i = 0; i < _players.length; i++) {
      _simulatedScores[_players[i].id] = List<int>.from(
        templates[i % templates.length],
      );
    }
  }

  Map<String, int> get playerCourseHandicaps {
    final map = <String, int>{};
    final slope = _course.slope;
    final rating = _course.rating;
    final par = _course.par;

    for (final player in _players) {
      final slopeFactor = slope / 113.0;
      final ch = (player.handicapIndex * slopeFactor + (rating - par)).round();
      map[player.id] = ch;
    }
    return map;
  }

  Map<String, List<int>> get activeScores {
    final result = <String, List<int>>{};
    final useLiveCard =
        !_useSimulatedScores && scorecardController.players.length >= 2;

    for (final player in _players) {
      final scores = <int>[];
      final simList = _simulatedScores[player.id] ?? List.filled(18, 4);

      for (var i = 0; i < 18; i++) {
        if (i + 1 > _throughHole) {
          scores.add(0);
          continue;
        }
        if (useLiveCard) {
          final holeScore = scorecardController.getScoreForPlayer(
            player.id,
            i + 1,
          );
          scores.add(holeScore.strokes);
        } else {
          scores.add(i < simList.length ? simList[i] : _course.holes[i].par);
        }
      }
      result[player.id] = scores;
    }

    return result;
  }

  StablefordQuotaResult get gameResult {
    return useCase.evaluateFlightQuota(
      holes: _course.holes,
      players: _players,
      playerScores: activeScores,
      playerCourseHandicaps: playerCourseHandicaps,
      pointScale: _pointScale,
      basis: _basis,
      stakePerPoint: _stakePerPoint,
    );
  }

  void setPointScale(StablefordPointScale scale) {
    if (_pointScale != scale) {
      _pointScale = scale;
      notifyListeners();
    }
  }

  void setBasis(QuotaCalculationBasis basis) {
    if (_basis != basis) {
      _basis = basis;
      notifyListeners();
    }
  }

  void setStakePerPoint(double stake) {
    final clamped = stake.clamp(0.0, 100.0);
    if (_stakePerPoint != clamped) {
      _stakePerPoint = clamped;
      notifyListeners();
    }
  }

  void setThroughHole(int holeNumber) {
    final clamped = holeNumber.clamp(1, 18);
    if (_throughHole != clamped) {
      _throughHole = clamped;
      notifyListeners();
    }
  }

  void toggleSimulatedScores() {
    _useSimulatedScores = !_useSimulatedScores;
    notifyListeners();
  }

  void updateSimulatedScore(String playerId, int holeIndex, int strokes) {
    if (_simulatedScores.containsKey(playerId) &&
        holeIndex >= 0 &&
        holeIndex < 18) {
      _simulatedScores[playerId]![holeIndex] = strokes.clamp(1, 15);
      _useSimulatedScores = true;
      if (holeIndex + 1 > _throughHole) {
        _throughHole = holeIndex + 1;
      }
      notifyListeners();
    }
  }

  Future<StablefordQuotaSnapshot> saveSnapshot() async {
    _isSaving = true;
    notifyListeners();
    try {
      final snapshot = await repository.saveSnapshot(
        courseName: _course.name,
        result: gameResult,
      );
      _snapshots = [
        snapshot,
        ..._snapshots.where((s) => s.id != snapshot.id),
      ].take(30).toList();
      return snapshot;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> loadSnapshots() async {
    _snapshots = await repository.getRecentSnapshots();
    notifyListeners();
  }

  Future<void> clearSnapshots() async {
    await repository.clearSnapshots();
    _snapshots = [];
    notifyListeners();
  }
}
