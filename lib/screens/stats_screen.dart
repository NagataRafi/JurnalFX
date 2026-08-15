import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/account_data_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatters.dart';
import '../utils/trade_statistics.dart';
import '../widgets/empty_state.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/stat_card.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AccountDataProvider>();
    final settings = context.watch<SettingsProvider>();
    final account = data.selectedAccount;

    if (account == null) {
      return const EmptyState(
        title: 'Belum ada akun',
        message: 'Login dan pilih akun Myfxbook terlebih dahulu.',
      );
    }

    if (data.loadingDetails && data.history.isEmpty) {
      return const ListSkeleton(itemCount: 6);
    }

    if (data.history.where((t) => t.closeTime != null).isEmpty) {
      return const EmptyState(
        icon: Icons.query_stats_rounded,
        title: 'Belum ada statistik',
        message: 'Statistik lanjutan muncul setelah ada trade tertutup pada akun ini.',
      );
    }

    final stats = TradeStatistics.compute(data.history, data.dailyData);
    final periods = PeriodStats.buildComparison(data.history, account.balance);
    final locale = settings.numberLocale;
    final textPrimary = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Trades', style: AppTextStyles.label(AppColors.neutral)),
                    Text('${stats.totalTrades}', style: AppTextStyles.figureMedium(textPrimary)),
                  ],
                ),
                const SizedBox(height: 12),
                _ProfitabilityBar(wins: stats.wins, losses: stats.losses),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${stats.wins} Menang (${stats.winRatePercent.toStringAsFixed(1)}%)',
                        style: AppTextStyles.label(AppColors.profit)),
                    Text('${stats.losses} Kalah', style: AppTextStyles.label(AppColors.loss)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Advanced Statistics', style: AppTextStyles.sectionTitle(textPrimary)),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.55,
          children: [
            StatCard(label: 'Longs Won %', value: '${stats.longsWonPercent.toStringAsFixed(1)}%'),
            StatCard(label: 'Shorts Won %', value: '${stats.shortsWonPercent.toStringAsFixed(1)}%'),
            StatCard(
              label: 'Profit Factor',
              value: stats.profitFactor.toStringAsFixed(2),
              tone: stats.profitFactor >= 1 ? StatTone.profit : StatTone.loss,
            ),
            StatCard(label: 'Std. Deviation', value: Formatters.number(stats.standardDeviation, locale)),
            StatCard(
              label: 'Sharpe Ratio',
              value: stats.sharpeRatio.toStringAsFixed(2),
              tone: stats.sharpeRatio >= 0 ? StatTone.profit : StatTone.loss,
            ),
            StatCard(label: 'Z-Score', value: stats.zScore.toStringAsFixed(2)),
            StatCard.signed(
              label: 'Expectancy',
              numericValue: stats.expectancy,
              formattedValue: Formatters.currency(stats.expectancy, account.currency, locale),
            ),
            StatCard(
              label: 'Avg. Win',
              value: Formatters.currency(stats.avgWinCurrency, account.currency, locale),
              tone: StatTone.profit,
              subtitle: Formatters.pips(stats.avgWinPips),
            ),
            StatCard(
              label: 'Avg. Loss',
              value: Formatters.currency(-stats.avgLossCurrency, account.currency, locale),
              tone: StatTone.loss,
              subtitle: Formatters.pips(-stats.avgLossPips),
            ),
            StatCard(
              label: 'Best Trade',
              value: stats.bestTrade == null
                  ? '-'
                  : Formatters.currency(stats.bestTrade!.profit, account.currency, locale),
              tone: StatTone.profit,
              subtitle: Formatters.date(stats.bestTrade?.closeTime),
            ),
            StatCard(
              label: 'Worst Trade',
              value: stats.worstTrade == null
                  ? '-'
                  : Formatters.currency(stats.worstTrade!.profit, account.currency, locale),
              tone: StatTone.loss,
              subtitle: Formatters.date(stats.worstTrade?.closeTime),
            ),
            StatCard(label: 'Total Pips', value: Formatters.pips(stats.totalPips)),
            StatCard(label: 'Total Lots', value: Formatters.number(stats.totalLots, locale)),
            StatCard(
              label: 'Commission',
              value: Formatters.currency(stats.totalCommission, account.currency, locale),
            ),
            StatCard(
              label: 'AHPR',
              value: '${stats.ahpr.toStringAsFixed(3)}%',
              subtitle: 'Estimasi harian',
            ),
            StatCard(
              label: 'GHPR',
              value: '${stats.ghpr.toStringAsFixed(3)}%',
              subtitle: 'Estimasi harian',
            ),
            StatCard(
              label: 'Avg. Trade Length',
              value: _formatDuration(stats.avgTradeLength),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text('Periods Comparison', style: AppTextStyles.sectionTitle(textPrimary)),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: _PeriodsTable(periods: periods, currency: account.currency, locale: locale),
            ),
          ),
        ),
      ],
    );
  }

  static String _formatDuration(Duration d) {
    if (d.inDays > 0) return '${d.inDays}h ${d.inHours % 24}j';
    if (d.inHours > 0) return '${d.inHours}j ${d.inMinutes % 60}m';
    return '${d.inMinutes}m';
  }
}

class _ProfitabilityBar extends StatelessWidget {
  final int wins;
  final int losses;

  const _ProfitabilityBar({required this.wins, required this.losses});

  @override
  Widget build(BuildContext context) {
    final total = wins + losses;
    if (total == 0) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Container(height: 14, color: AppColors.neutral.withOpacity(0.3)),
      );
    }
    final winFraction = wins / total;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 14,
        child: Row(
          children: [
            Expanded(
              flex: (winFraction * 1000).round().clamp(1, 999),
              child: Container(color: AppColors.profit),
            ),
            Expanded(
              flex: ((1 - winFraction) * 1000).round().clamp(1, 999),
              child: Container(color: AppColors.loss),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodsTable extends StatelessWidget {
  final List<PeriodStats> periods;
  final String currency;
  final String locale;

  const _PeriodsTable({required this.periods, required this.currency, required this.locale});

  @override
  Widget build(BuildContext context) {
    final textPrimary = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;
    final headerStyle = AppTextStyles.label(AppColors.neutral);
    const cellPadding = EdgeInsets.symmetric(horizontal: 10, vertical: 8);

    TableRow row(List<Widget> cells, {bool header = false}) => TableRow(
          decoration: header
              ? null
              : BoxDecoration(
                  border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
                ),
          children: [for (final c in cells) Padding(padding: cellPadding, child: c)],
        );

    Widget headerText(String s) => Text(s, style: headerStyle);
    Widget valueText(String s, {Color? color}) => Text(
          s,
          style: AppTextStyles.figureSmall(color ?? textPrimary),
        );

    return Table(
      defaultColumnWidth: const IntrinsicColumnWidth(),
      children: [
        row([
          headerText('Period'),
          headerText('Gain'),
          headerText('Profit'),
          headerText('Pips'),
          headerText('Win %'),
          headerText('Trades'),
          headerText('Lots'),
        ], header: true),
        for (final p in periods)
          row([
            Text(p.label,
                style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary, fontSize: 13)),
            valueText(
              Formatters.percent(p.gainPercent),
              color: p.gainPercent >= 0 ? AppColors.profit : AppColors.loss,
            ),
            valueText(
              Formatters.currency(p.profit, currency, locale),
              color: p.profit >= 0 ? AppColors.profit : AppColors.loss,
            ),
            valueText(Formatters.pips(p.pips)),
            valueText('${p.winRatePercent.toStringAsFixed(1)}%'),
            valueText('${p.trades}'),
            valueText(Formatters.number(p.lots, locale)),
          ]),
      ],
    );
  }
}
