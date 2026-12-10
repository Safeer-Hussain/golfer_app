import 'package:flutter/material.dart';

import '../../core/di/service_locator.dart';
import '../../core/utils/app_feedback.dart';
import 'stableford_quota_controller.dart';
import 'widgets/quota_cockpit_card.dart';
import 'widgets/quota_history_modal.dart';
import 'widgets/quota_hole_matrix.dart';
import 'widgets/quota_leaderboard_card.dart';
import 'widgets/quota_rules_modal.dart';

class StablefordQuotaView extends StatefulWidget {
  const StablefordQuotaView({super.key});

  @override
  State<StablefordQuotaView> createState() => _StablefordQuotaViewState();
}

class _StablefordQuotaViewState extends State<StablefordQuotaView> {
  late final StablefordQuotaController _controller;
  final ScrollController _portraitScrollController = ScrollController();
  final ScrollController _landscapeLeftController = ScrollController();
  final ScrollController _landscapeRightController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = sl<StablefordQuotaController>();
  }

  @override
  void dispose() {
    _portraitScrollController.dispose();
    _landscapeLeftController.dispose();
    _landscapeRightController.dispose();
    super.dispose();
  }

  void _showRulesModal(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const QuotaRulesModal(),
    );
  }

  Future<void> _openHistoryModal(BuildContext context) async {
    await _controller.loadSnapshots();
    if (!context.mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: colorScheme.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => QuotaHistoryModal(
        snapshots: _controller.snapshots,
        onClear: () async {
          await _controller.clearSnapshots();
          if (ctx.mounted) {
            Navigator.of(ctx).pop();
            AppFeedback.showInfo(context, 'Quota snapshots cleared');
          }
        },
      ),
    );
  }

  Future<void> _logAndShareSnapshot(BuildContext context) async {
    final snapshot = await _controller.saveSnapshot();
    if (context.mounted) {
      AppFeedback.showSuccess(
        context,
        'Quota Snapshot Logged: ${snapshot.summaryText}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final result = _controller.gameResult;

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            title: const Text('Stableford Quota Engine'),
            toolbarHeight: isLandscape ? 42 : kToolbarHeight,
            actions: [
              IconButton(
                tooltip: 'Quota Format Rules',
                icon: const Icon(Icons.help_outline_rounded),
                onPressed: () => _showRulesModal(context),
              ),
              IconButton(
                tooltip: 'Quota Snapshot History',
                icon: const Icon(Icons.history_rounded),
                onPressed: () => _openHistoryModal(context),
              ),
              IconButton(
                tooltip: 'Toggle Simulation Demo',
                icon: Icon(
                  _controller.useSimulatedScores
                      ? Icons.casino_rounded
                      : Icons.casino_outlined,
                ),
                onPressed: () {
                  _controller.toggleSimulatedScores();
                  AppFeedback.showInfo(
                    context,
                    _controller.useSimulatedScores
                        ? 'Simulation flight mode active'
                        : 'Synced with active scorecard',
                  );
                },
              ),
            ],
          ),
          body: isLandscape
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: SingleChildScrollView(
                        controller: _landscapeLeftController,
                        padding: const EdgeInsets.fromLTRB(14, 8, 12, 80),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            QuotaCockpitCard(
                              result: result,
                              throughHole: _controller.throughHole,
                              onPointScaleChanged: _controller.setPointScale,
                              onBasisChanged: _controller.setBasis,
                              onStakeChanged: _controller.setStakePerPoint,
                              onThroughHoleChanged: _controller.setThroughHole,
                            ),
                            const SizedBox(height: 12),
                            QuotaLeaderboardCard(
                              standings: result.standings,
                              stakePerPoint: result.stakePerPoint,
                            ),
                          ],
                        ),
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      color: colorScheme.outlineVariant,
                    ),
                    Expanded(
                      flex: 6,
                      child: SingleChildScrollView(
                        controller: _landscapeRightController,
                        padding: const EdgeInsets.fromLTRB(12, 8, 14, 80),
                        child: QuotaHoleMatrix(
                          holeResults: result.holeResults,
                          players: _controller.players,
                          pointScale: result.pointScale,
                          onScoreChanged: _controller.updateSimulatedScore,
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
                      QuotaCockpitCard(
                        result: result,
                        throughHole: _controller.throughHole,
                        onPointScaleChanged: _controller.setPointScale,
                        onBasisChanged: _controller.setBasis,
                        onStakeChanged: _controller.setStakePerPoint,
                        onThroughHoleChanged: _controller.setThroughHole,
                      ),
                      const SizedBox(height: 14),
                      QuotaLeaderboardCard(
                        standings: result.standings,
                        stakePerPoint: result.stakePerPoint,
                      ),
                      const SizedBox(height: 14),
                      QuotaHoleMatrix(
                        holeResults: result.holeResults,
                        players: _controller.players,
                        pointScale: result.pointScale,
                        onScoreChanged: _controller.updateSimulatedScore,
                      ),
                    ],
                  ),
                ),
          floatingActionButton: FloatingActionButton.extended(
            heroTag: 'fab_stableford_quota_log',
            onPressed: _controller.isSaving
                ? null
                : () => _logAndShareSnapshot(context),
            icon: const Icon(Icons.save_rounded, size: 18),
            label: const Text('LOG QUOTA PACE'),
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
          ),
        );
      },
    );
  }
}
