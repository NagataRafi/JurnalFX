import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

enum StatTone { neutral, profit, loss, auto }

/// A single metric tile used across Dashboard/Stats screens
/// (e.g. "Gain 12.4%", "Drawdown 3.1%").
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final StatTone tone;
  final IconData? icon;
  final String? subtitle;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.tone = StatTone.neutral,
    this.icon,
    this.subtitle,
  });

  /// Convenience constructor that colors [value] green/red based on the
  /// sign of [numericValue].
  factory StatCard.signed({
    required String label,
    required double numericValue,
    required String formattedValue,
    IconData? icon,
    String? subtitle,
  }) {
    return StatCard(
      label: label,
      value: formattedValue,
      tone: numericValue > 0
          ? StatTone.profit
          : (numericValue < 0 ? StatTone.loss : StatTone.neutral),
      icon: icon,
      subtitle: subtitle,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textSecondary = theme.textTheme.bodySmall?.color ?? AppColors.darkTextSecondary;
    final textPrimary = theme.textTheme.bodyLarge?.color ?? AppColors.darkTextPrimary;

    Color valueColor;
    switch (tone) {
      case StatTone.profit:
        valueColor = AppColors.profit;
        break;
      case StatTone.loss:
        valueColor = AppColors.loss;
        break;
      case StatTone.neutral:
      case StatTone.auto:
        valueColor = textPrimary;
        break;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15, color: textSecondary),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: AppTextStyles.label(textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: AppTextStyles.figureMedium(valueColor),
              overflow: TextOverflow.ellipsis,
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(subtitle!, style: AppTextStyles.label(textSecondary)),
            ],
          ],
        ),
      ),
    );
  }
}
