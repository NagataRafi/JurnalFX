import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/account.dart';
import '../models/trade.dart';
import '../providers/account_data_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/calendar_cell.dart';
import '../widgets/empty_state.dart';
import '../widgets/loading_skeleton.dart';

class _DayStats {
  double profit = 0;
  double pips = 0;
  int trades = 0;
  int wins = 0;
}

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selected;

  static const _weekdayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _monthLabels = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];

  Map<DateTime, _DayStats> _groupByDay(List<Trade> history) {
    final map = <DateTime, _DayStats>{};
    for (final t in history) {
      final close = t.closeTime;
      if (close == null) continue;
      final key = DateTime(close.year, close.month, close.day);
      final stat = map.putIfAbsent(key, () => _DayStats());
      stat.profit += t.profit;
      stat.pips += t.pips;
      stat.trades += 1;
      if (t.isWin) stat.wins += 1;
    }
    return map;
  }

  void _changeMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _selected = null;
    });
  }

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
      return const ListSkeleton(itemCount: 4);
    }

    final byDay = _groupByDay(data.history);

    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday; // 1=Mon
    final leadingBlanks = firstWeekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth) / 7).ceil() * 7;

    double monthProfit = 0;
    int monthTrades = 0;
    int monthWins = 0;
    double maxAbsProfit = 0;
    for (var d = 1; d <= daysInMonth; d++) {
      final stat = byDay[DateTime(_month.year, _month.month, d)];
      if (stat != null) {
        monthProfit += stat.profit;
        monthTrades += stat.trades;
        monthWins += stat.wins;
        if (stat.profit.abs() > maxAbsProfit) maxAbsProfit = stat.profit.abs();
      }
    }
    final winRate = monthTrades == 0 ? 0.0 : (monthWins / monthTrades) * 100;
    final today = DateTime.now();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: _SummaryItem(
                    label: 'Profit Bulan Ini',
                    value: Formatters.currency(monthProfit, account.currency, settings.numberLocale),
                    color: monthProfit >= 0 ? AppColors.profit : AppColors.loss,
                  ),
                ),
                Container(width: 1, height: 36, color: Theme.of(context).dividerColor),
                Expanded(
                  child: _SummaryItem(
                    label: 'Win Rate',
                    value: '${winRate.toStringAsFixed(1)}%',
                    color: Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white,
                  ),
                ),
                Container(width: 1, height: 36, color: Theme.of(context).dividerColor),
                Expanded(
                  child: _SummaryItem(
                    label: 'Total Trade',
                    value: '$monthTrades',
                    color: Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              icon: const Icon(Icons.chevron_left_rounded),
              onPressed: () => _changeMonth(-1),
            ),
            Text(
              '${_monthLabels[_month.month - 1]} ${_month.year}',
              style: AppTextStyles.sectionTitle(
                Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.chevron_right_rounded),
              onPressed: () => _changeMonth(1),
            ),
          ],
        ),
        Row(
          children: [
            for (final w in _weekdayLabels)
              Expanded(
                child: Center(
                  child: Text(w, style: AppTextStyles.label(AppColors.neutral)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
          itemCount: totalCells,
          itemBuilder: (context, index) {
            final dayNum = index - leadingBlanks + 1;
            final inMonth = dayNum >= 1 && dayNum <= daysInMonth;
            final date = inMonth ? DateTime(_month.year, _month.month, dayNum) : null;
            final stat = date == null ? null : byDay[date];
            final intensity = (maxAbsProfit == 0 || stat == null)
                ? 0.0
                : (stat.profit.abs() / maxAbsProfit).clamp(0.0, 1.0);
            final isToday = date != null &&
                date.year == today.year &&
                date.month == today.month &&
                date.day == today.day;
            final isSelected = date != null && _selected == date;

            return CalendarCell(
              day: inMonth ? dayNum : (date?.day ?? 0),
              profit: stat?.profit,
              intensity: intensity,
              inCurrentMonth: inMonth,
              isToday: isToday,
              isSelected: isSelected,
              onTap: date == null ? null : () => setState(() => _selected = date),
            );
          },
        ),
        const SizedBox(height: 16),
        if (_selected != null)
          _DayDetailCard(
            date: _selected!,
            stat: byDay[_selected!],
            account: account,
            locale: settings.numberLocale,
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Ketuk salah satu tanggal untuk melihat detail profit/loss harian.',
              textAlign: TextAlign.center,
              style: AppTextStyles.label(AppColors.neutral),
            ),
          ),
      ],
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryItem({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: AppTextStyles.label(AppColors.neutral)),
        const SizedBox(height: 4),
        Text(value, style: AppTextStyles.figureSmall(color), textAlign: TextAlign.center),
      ],
    );
  }
}

class _DayDetailCard extends StatelessWidget {
  final DateTime date;
  final _DayStats? stat;
  final Account account;
  final String locale;

  const _DayDetailCard({
    required this.date,
    required this.stat,
    required this.account,
    required this.locale,
  });

  @override
  Widget build(BuildContext context) {
    final hasTrading = stat != null && stat!.trades > 0;
    final profit = stat?.profit ?? 0;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(Formatters.date(date, pattern: 'EEEE, dd MMMM yyyy'),
                style: AppTextStyles.sectionTitle(
                    Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white)),
            const SizedBox(height: 12),
            if (!hasTrading)
              Text('Tidak ada trading pada tanggal ini.',
                  style: AppTextStyles.label(AppColors.neutral))
            else
              Row(
                children: [
                  Expanded(
                    child: _SummaryItem(
                      label: 'Profit/Loss',
                      value: Formatters.currency(profit, account.currency, locale),
                      color: profit >= 0 ? AppColors.profit : AppColors.loss,
                    ),
                  ),
                  Expanded(
                    child: _SummaryItem(
                      label: 'Pips',
                      value: Formatters.pips(stat!.pips),
                      color: stat!.pips >= 0 ? AppColors.profit : AppColors.loss,
                    ),
                  ),
                  Expanded(
                    child: _SummaryItem(
                      label: 'Jumlah Trade',
                      value: '${stat!.trades}',
                      color: Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
