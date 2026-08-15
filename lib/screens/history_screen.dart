import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/trade.dart';
import '../providers/account_data_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/loading_skeleton.dart';

enum _RangeFilter { all, today, thisWeek, thisMonth, custom }

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  _RangeFilter _filter = _RangeFilter.all;
  DateTimeRange? _customRange;
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: _customRange ??
          DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now),
    );
    if (picked != null) {
      setState(() {
        _customRange = picked;
        _filter = _RangeFilter.custom;
      });
    }
  }

  bool _inRange(DateTime date) {
    final now = DateTime.now();
    switch (_filter) {
      case _RangeFilter.all:
        return true;
      case _RangeFilter.today:
        return date.year == now.year && date.month == now.month && date.day == now.day;
      case _RangeFilter.thisWeek:
        final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
        final start = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
        return !date.isBefore(start);
      case _RangeFilter.thisMonth:
        return date.year == now.year && date.month == now.month;
      case _RangeFilter.custom:
        if (_customRange == null) return true;
        final start = _customRange!.start;
        final end = DateTime(_customRange!.end.year, _customRange!.end.month,
            _customRange!.end.day, 23, 59, 59);
        return !date.isBefore(start) && !date.isAfter(end);
    }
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
      return const ListSkeleton();
    }

    final closed = data.history.where((t) => t.closeTime != null).toList()
      ..sort((a, b) => b.closeTime!.compareTo(a.closeTime!));

    final filtered = closed.where((t) {
      if (!_inRange(t.closeTime!)) return false;
      if (_query.isEmpty) return true;
      return t.symbol.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Cari pair (mis. EURUSD)',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
              contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
            ),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _FilterChip(
                label: 'Semua',
                selected: _filter == _RangeFilter.all,
                onTap: () => setState(() => _filter = _RangeFilter.all),
              ),
              _FilterChip(
                label: 'Hari Ini',
                selected: _filter == _RangeFilter.today,
                onTap: () => setState(() => _filter = _RangeFilter.today),
              ),
              _FilterChip(
                label: 'Minggu Ini',
                selected: _filter == _RangeFilter.thisWeek,
                onTap: () => setState(() => _filter = _RangeFilter.thisWeek),
              ),
              _FilterChip(
                label: 'Bulan Ini',
                selected: _filter == _RangeFilter.thisMonth,
                onTap: () => setState(() => _filter = _RangeFilter.thisMonth),
              ),
              _FilterChip(
                label: _customRange == null
                    ? 'Custom'
                    : '${Formatters.date(_customRange!.start)} - ${Formatters.date(_customRange!.end)}',
                selected: _filter == _RangeFilter.custom,
                onTap: _pickCustomRange,
                icon: Icons.date_range_outlined,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Tidak ada trade',
                  message: closed.isEmpty
                      ? 'Belum ada riwayat trade tertutup pada akun ini.'
                      : 'Tidak ada trade yang cocok dengan filter/pencarian.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _TradeTile(
                    trade: filtered[i],
                    currency: account.currency,
                    locale: settings.numberLocale,
                  ),
                ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        avatar: icon == null ? null : Icon(icon, size: 15),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.accentBlue.withOpacity(0.22),
        labelStyle: TextStyle(
          color: selected ? AppColors.accentBlue : null,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12.5,
        ),
      ),
    );
  }
}

class _TradeTile extends StatelessWidget {
  final Trade trade;
  final String currency;
  final String locale;

  const _TradeTile({required this.trade, required this.currency, required this.locale});

  @override
  Widget build(BuildContext context) {
    final isBuy = trade.action == TradeAction.buy;
    final profitColor = trade.profit >= 0 ? AppColors.profit : AppColors.loss;
    final textPrimary = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: (isBuy ? AppColors.profit : AppColors.loss).withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Icon(
                isBuy ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                color: isBuy ? AppColors.profit : AppColors.loss,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        trade.symbol.isEmpty ? '-' : trade.symbol,
                        style: TextStyle(fontWeight: FontWeight.w700, color: textPrimary),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isBuy ? 'BUY' : 'SELL',
                        style: TextStyle(
                          color: isBuy ? AppColors.profit : AppColors.loss,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${trade.lots.toStringAsFixed(2)} lot · '
                    '${trade.openPrice.toStringAsFixed(5)} -> ${trade.closePrice?.toStringAsFixed(5) ?? '-'}',
                    style: AppTextStyles.label(AppColors.neutral),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.dateTime(trade.closeTime),
                    style: AppTextStyles.label(AppColors.neutral),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.currency(trade.profit, currency, locale),
                  style: AppTextStyles.figureSmall(profitColor),
                ),
                const SizedBox(height: 2),
                Text(Formatters.pips(trade.pips), style: AppTextStyles.label(AppColors.neutral)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
