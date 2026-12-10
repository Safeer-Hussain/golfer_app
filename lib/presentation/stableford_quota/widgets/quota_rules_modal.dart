import 'package:flutter/material.dart';

class QuotaRulesModal extends StatelessWidget {
  const QuotaRulesModal({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surfaceContainer,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    color: colorScheme.primary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Stableford Quota Rules & Format',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _buildRuleRow(
                context,
                title: 'Target Quota (36 Minus Handicap)',
                body: 'Each player receives an 18-hole point target computed as 36 minus their Handicap Index (or Course Handicap). Because the quota embeds your handicap, holes are scored gross vs par.',
              ),
              _buildRuleRow(
                context,
                title: 'Point Scoring Values',
                body: 'Standard Scale awards Double Bogey+ = 0 pts, Bogey = 1 pt, Par = 2 pts, Birdie = 3 pts, Eagle = 4 pts, Albatross = 5 pts. Chicago Bonus awards Birdie = 4, Eagle = 8, Albatross = 12.',
              ),
              _buildRuleRow(
                context,
                title: 'Real-Time Pace +/- Indicator',
                body: 'Expected Pace = Target Quota x (Holes Played / 18). Positive Pace (+pts) shows you are outperforming your quota trajectory; Negative Pace (-pts) tracks your mid-round deficit.',
              ),
              _buildRuleRow(
                context,
                title: 'Zero-Sum Settlement Purse',
                body: 'Each point above or below quota pace settles pairwise against every other member of the flight at the configured dollar-per-point stake.',
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('GOT IT'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRuleRow(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            body,
            style: TextStyle(
              fontSize: 12,
              color: colorScheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}
