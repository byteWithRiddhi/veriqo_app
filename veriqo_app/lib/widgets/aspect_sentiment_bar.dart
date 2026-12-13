import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/theme/app_colors.dart';

/// Segmented horizontal bar displaying positive, neutral, and negative
/// sentiment distribution for a single product aspect.
class AspectSentimentBar extends StatelessWidget {
  const AspectSentimentBar({
    super.key,
    required this.aspect,
    this.showLabels = true,
  });

  final AspectSentiment aspect;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    final total = aspect.totalMentions;
    final posPct = (aspect.positiveShare * 100).round();
    final neuPct = (aspect.neutralShare * 100).round();
    final negPct = (aspect.negativeShare * 100).round();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                aspect.aspectLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '$posPct% Positive • $total mentions',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 9,
              child: total == 0
                  ? Container(color: AppColors.borderLight)
                  : Row(
                      children: [
                        if (aspect.positiveCount > 0)
                          Expanded(
                            flex: aspect.positiveCount,
                            child: Container(color: AppColors.positive),
                          ),
                        if (aspect.neutralCount > 0)
                          Expanded(
                            flex: aspect.neutralCount,
                            child: Container(color: AppColors.neutral),
                          ),
                        if (aspect.negativeCount > 0)
                          Expanded(
                            flex: aspect.negativeCount,
                            child: Container(color: AppColors.negative),
                          ),
                      ],
                    ),
            ),
          ),
          if (showLabels) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                _LegendPill(label: '$posPct% Pos', color: AppColors.positive),
                const SizedBox(width: 8),
                _LegendPill(label: '$neuPct% Neu', color: AppColors.neutral),
                const SizedBox(width: 8),
                _LegendPill(label: '$negPct% Neg', color: AppColors.negative),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendPill extends StatelessWidget {
  const _LegendPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
        ),
      ],
    );
  }
}
