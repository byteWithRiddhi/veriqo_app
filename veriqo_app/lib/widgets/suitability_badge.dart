import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/services/suitability_service.dart';
import 'package:veriqo_app/theme/app_colors.dart';

/// Interactive chip showing a product's personalised suitability score
/// or an "Insufficient Evidence" safeguard alert.
class SuitabilityBadge extends StatelessWidget {
  const SuitabilityBadge({
    super.key,
    required this.product,
    required this.rawWeights,
    this.compact = false,
  });

  final Product product;
  final Map<String, double> rawWeights;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final result = SuitabilityService.evaluate(
      product: product,
      rawWeights: rawWeights,
    );

    if (!result.hasSufficientEvidence) {
      return InkWell(
        onTap: () => _showExplanationSheet(context, result),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 7 : 10,
            vertical: compact ? 3 : 5,
          ),
          decoration: BoxDecoration(
            color: AppColors.neutralBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.neutral.withValues(alpha: 0.4)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 13,
                color: AppColors.neutral,
              ),
              const SizedBox(width: 4),
              Text(
                'Insufficient Evidence',
                style: TextStyle(
                  fontSize: compact ? 10 : 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.neutral,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final scoreInt = result.score?.round() ?? 0;
    final isHigh = scoreInt >= 75;
    final badgeBg = isHigh ? AppColors.positiveBg : AppColors.softLavender;
    final badgeColor = isHigh ? AppColors.tealDark : AppColors.deepNavy;

    return InkWell(
      onTap: () => _showExplanationSheet(context, result),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 10,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          color: badgeBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: badgeColor.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.tune_rounded,
              size: compact ? 12 : 14,
              color: badgeColor,
            ),
            const SizedBox(width: 4),
            Text(
              '$scoreInt% Match',
              style: TextStyle(
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w700,
                color: badgeColor,
              ),
            ),
            if (!compact) ...[
              const SizedBox(width: 3),
              Icon(
                Icons.help_outline_rounded,
                size: 11,
                color: badgeColor.withValues(alpha: 0.7),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showExplanationSheet(BuildContext context, SuitabilityResult result) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: result.hasSufficientEvidence
                        ? AppColors.tealLight
                        : AppColors.neutralBg,
                    child: Icon(
                      result.hasSufficientEvidence
                          ? Icons.insights_rounded
                          : Icons.shield_outlined,
                      color: result.hasSufficientEvidence
                          ? AppColors.tealDark
                          : AppColors.neutral,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.hasSufficientEvidence
                              ? '${result.score?.round()}% Priority Alignment'
                              : 'Insufficient Review Evidence',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.deepNavy,
                          ),
                        ),
                        Text(
                          '${product.name} (${product.category.label})',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.offWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderLight),
                ),
                child: Text(
                  result.explanation,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Note: This score is a mathematical alignment with your selected priority weights, not an objective guarantee or probability of satisfaction.',
                style: TextStyle(
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
