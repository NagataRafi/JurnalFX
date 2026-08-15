import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// One day cell in the profit calendar grid. [intensity] (0..1) controls
/// the shade of green/red relative to the month's best profit/loss day.
class CalendarCell extends StatelessWidget {
  final int day;
  final double? profit;
  final double intensity;
  final bool isToday;
  final bool isSelected;
  final bool inCurrentMonth;
  final VoidCallback? onTap;

  const CalendarCell({
    super.key,
    required this.day,
    required this.profit,
    required this.intensity,
    required this.inCurrentMonth,
    this.isToday = false,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasTrading = profit != null;

    Color bg;
    Color fg;
    if (!inCurrentMonth) {
      bg = Colors.transparent;
      fg = (theme.textTheme.bodySmall?.color ?? AppColors.darkTextSecondary)
          .withOpacity(0.3);
    } else if (!hasTrading) {
      bg = theme.brightness == Brightness.dark
          ? AppColors.darkSurfaceAlt
          : AppColors.lightSurfaceAlt;
      fg = theme.textTheme.bodySmall?.color ?? AppColors.darkTextSecondary;
    } else if (profit! >= 0) {
      bg = AppColors.profitShade(intensity);
      fg = Colors.white;
    } else {
      bg = AppColors.lossShade(intensity);
      fg = Colors.white;
    }

    return GestureDetector(
      onTap: inCurrentMonth ? onTap : null,
      child: AspectRatio(
        aspectRatio: 1,
        child: Container(
          margin: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(9),
            border: isSelected
                ? Border.all(color: AppColors.accentBlue, width: 2)
                : (isToday
                    ? Border.all(color: fg.withOpacity(0.6), width: 1)
                    : null),
          ),
          alignment: Alignment.center,
          child: Text(
            '$day',
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
