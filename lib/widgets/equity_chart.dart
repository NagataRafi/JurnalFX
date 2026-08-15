import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/daily_data.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Equity growth line chart with a daily-profit bar overlay, drawn in the
/// same coordinate rectangle so they line up perfectly regardless of
/// fl_chart's internal per-chart-type margins: the bars are hand-drawn
/// (not a second fl_chart chart) and stacked behind the line via [Stack].
class EquityChart extends StatelessWidget {
  final List<DailyData> data;
  final int maxPoints;

  const EquityChart({super.key, required this.data, this.maxPoints = 60});

  @override
  Widget build(BuildContext context) {
    final textSecondary = Theme.of(context).textTheme.bodySmall?.color ??
        AppColors.darkTextSecondary;

    if (data.isEmpty) {
      return SizedBox(
        height: 220,
        child: Center(
          child: Text('Belum ada data harian', style: AppTextStyles.label(textSecondary)),
        ),
      );
    }

    final sorted = [...data]..sort((a, b) => a.date.compareTo(b.date));
    final window = sorted.length > maxPoints
        ? sorted.sublist(sorted.length - maxPoints)
        : sorted;

    final balances = window.map((d) => d.balance).toList();
    final minBalance = balances.reduce((a, b) => a < b ? a : b);
    final maxBalance = balances.reduce((a, b) => a > b ? a : b);
    final balanceRange = (maxBalance - minBalance).abs();
    final yPadding = balanceRange == 0 ? (maxBalance.abs() * 0.05 + 1) : balanceRange * 0.15;

    final maxAbsProfit = window
        .map((d) => d.profit.abs())
        .fold<double>(0, (a, b) => a > b ? a : b);

    final netUp = window.last.balance >= window.first.balance;
    final lineColor = netUp ? AppColors.profit : AppColors.accentBlue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _LegendDot(color: lineColor, label: 'Equity'),
            const SizedBox(width: 16),
            _LegendDot(color: AppColors.profit, label: 'Profit'),
            const SizedBox(width: 6),
            _LegendDot(color: AppColors.loss, label: 'Loss'),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 200,
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final d in window)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1),
                            child: FractionallySizedBox(
                              alignment: Alignment.bottomCenter,
                              heightFactor: maxAbsProfit == 0
                                  ? 0
                                  : (d.profit.abs() / maxAbsProfit).clamp(0.02, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: (d.profit >= 0 ? AppColors.profit : AppColors.loss)
                                      .withOpacity(0.28),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: LineChart(
                  LineChartData(
                    minX: 0,
                    maxX: (window.length - 1).toDouble(),
                    minY: minBalance - yPadding,
                    maxY: maxBalance + yPadding,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [
                          for (var i = 0; i < window.length; i++)
                            FlSpot(i.toDouble(), window[i].balance),
                        ],
                        isCurved: true,
                        curveSmoothness: 0.25,
                        color: lineColor,
                        barWidth: 2.5,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              lineColor.withOpacity(0.22),
                              lineColor.withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_shortDate(window.first.date), style: AppTextStyles.label(textSecondary)),
            Text(_shortDate(window.last.date), style: AppTextStyles.label(textSecondary)),
          ],
        ),
      ],
    );
  }

  static String _shortDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final textSecondary = Theme.of(context).textTheme.bodySmall?.color ??
        AppColors.darkTextSecondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.label(textSecondary)),
      ],
    );
  }
}
