import 'dart:math' as math;

import '../models/daily_data.dart';
import '../models/trade.dart';

/// Derived "Advanced Statistics" for a set of closed trades.
///
/// Some figures here are estimates rather than exact broker-reported
/// numbers, because the Myfxbook API doesn't expose the raw inputs a
/// broker terminal would (e.g. equity at the instant each trade opened).
/// Where that applies it's called out in the field doc comment so the UI
/// can label it as an estimate instead of presenting it as exact.
class TradeStatistics {
  final int totalTrades;
  final int wins;
  final int losses;
  final double longsWonPercent;
  final double shortsWonPercent;
  final double profitFactor;
  final double standardDeviation;
  final double sharpeRatio;
  final double zScore;
  final double expectancy;
  final double avgWinCurrency;
  final double avgLossCurrency;
  final double avgWinPips;
  final double avgLossPips;
  final Trade? bestTrade;
  final Trade? worstTrade;
  final double totalPips;
  final double totalLots;
  final double totalCommission;

  /// Arithmetic Holding Period Return, estimated from daily P/L relative
  /// to that day's ending balance (not exact equity-at-risk).
  final double ahpr;

  /// Geometric Holding Period Return, same estimation basis as [ahpr].
  final double ghpr;

  final Duration avgTradeLength;

  const TradeStatistics({
    required this.totalTrades,
    required this.wins,
    required this.losses,
    required this.longsWonPercent,
    required this.shortsWonPercent,
    required this.profitFactor,
    required this.standardDeviation,
    required this.sharpeRatio,
    required this.zScore,
    required this.expectancy,
    required this.avgWinCurrency,
    required this.avgLossCurrency,
    required this.avgWinPips,
    required this.avgLossPips,
    required this.bestTrade,
    required this.worstTrade,
    required this.totalPips,
    required this.totalLots,
    required this.totalCommission,
    required this.ahpr,
    required this.ghpr,
    required this.avgTradeLength,
  });

  double get winRatePercent => totalTrades == 0 ? 0 : (wins / totalTrades) * 100;

  factory TradeStatistics.compute(List<Trade> trades, List<DailyData> dailyData) {
    final closed = trades.where((t) => t.closeTime != null).toList();
    final n = closed.length;

    final wins = closed.where((t) => t.profit > 0).toList();
    final losses = closed.where((t) => t.profit < 0).toList();

    final longs = closed.where((t) => t.action == TradeAction.buy).toList();
    final shorts = closed.where((t) => t.action == TradeAction.sell).toList();
    final longsWon = longs.where((t) => t.profit > 0).length;
    final shortsWon = shorts.where((t) => t.profit > 0).length;

    final grossProfit = wins.fold<double>(0, (a, t) => a + t.profit);
    final grossLoss = losses.fold<double>(0, (a, t) => a + t.profit); // negative
    final profitFactor = grossLoss == 0
        ? (grossProfit > 0 ? double.infinity : 0.0)
        : grossProfit / grossLoss.abs();

    final profits = closed.map((t) => t.profit).toList();
    final mean = profits.isEmpty ? 0.0 : profits.reduce((a, b) => a + b) / profits.length;
    double variance = 0;
    if (profits.length > 1) {
      final sumSq = profits.fold<double>(0, (a, p) => a + math.pow(p - mean, 2));
      variance = sumSq / (profits.length - 1);
    }
    final stdDev = math.sqrt(variance);
    final sharpe = stdDev == 0 ? 0.0 : mean / stdDev;

    // Wald-Wolfowitz runs test Z-score: measures whether wins/losses are
    // streakier or choppier than pure chance would produce.
    final seq = closed.map((t) => t.profit >= 0).toList();
    double zScore = 0;
    if (seq.length > 1) {
      final w = seq.where((r) => r).length;
      final l = seq.length - w;
      if (w > 0 && l > 0) {
        var runs = 1;
        for (var i = 1; i < seq.length; i++) {
          if (seq[i] != seq[i - 1]) runs++;
        }
        final x = 2.0 * w * l;
        final denomInner = (x * (x - seq.length)) / (seq.length - 1);
        final double denom = denomInner > 0 ? math.sqrt(denomInner) : 0.0;
        zScore = denom == 0 ? 0.0 : (seq.length * (runs - 0.5) - x) / denom;
      }
    }

    final winRate = n == 0 ? 0.0 : wins.length / n;
    final lossRate = n == 0 ? 0.0 : losses.length / n;
    final avgWinCurrency = wins.isEmpty ? 0.0 : grossProfit / wins.length;
    final avgLossCurrency = losses.isEmpty ? 0.0 : grossLoss.abs() / losses.length;
    final expectancy = (winRate * avgWinCurrency) - (lossRate * avgLossCurrency);

    final avgWinPips =
        wins.isEmpty ? 0.0 : wins.fold<double>(0, (a, t) => a + t.pips) / wins.length;
    final avgLossPips = losses.isEmpty
        ? 0.0
        : losses.fold<double>(0, (a, t) => a + t.pips).abs() / losses.length;

    Trade? best;
    Trade? worst;
    for (final t in closed) {
      if (best == null || t.profit > best.profit) best = t;
      if (worst == null || t.profit < worst.profit) worst = t;
    }

    final totalPips = closed.fold<double>(0, (a, t) => a + t.pips);
    final totalLots = closed.fold<double>(0, (a, t) => a + t.lots);
    final totalCommission = closed.fold<double>(0, (a, t) => a + t.commission);

    final durations = closed
        .where((t) => t.openTime != null && t.closeTime != null)
        .map((t) => t.closeTime!.difference(t.openTime!))
        .toList();
    final avgTradeLength = durations.isEmpty
        ? Duration.zero
        : Duration(
            seconds: durations.fold<int>(0, (a, d) => a + d.inSeconds) ~/ durations.length,
          );

    // AHPR/GHPR estimated from daily P/L vs. that day's ending balance.
    final returns = <double>[];
    for (final d in dailyData) {
      if (d.balance == 0) continue;
      final r = d.profit / d.balance;
      returns.add(r.clamp(-0.99, 10.0));
    }
    final ahpr = returns.isEmpty
        ? 0.0
        : (returns.reduce((a, b) => a + b) / returns.length) * 100;
    double ghpr = 0.0;
    if (returns.isNotEmpty) {
      final sumLog = returns.fold<double>(0, (a, r) => a + math.log(1 + r));
      ghpr = (math.exp(sumLog / returns.length) - 1) * 100;
    }

    return TradeStatistics(
      totalTrades: n,
      wins: wins.length,
      losses: losses.length,
      longsWonPercent: longs.isEmpty ? 0 : (longsWon / longs.length) * 100,
      shortsWonPercent: shorts.isEmpty ? 0 : (shortsWon / shorts.length) * 100,
      profitFactor: profitFactor.isFinite ? profitFactor : 0,
      standardDeviation: stdDev,
      sharpeRatio: sharpe,
      zScore: zScore,
      expectancy: expectancy,
      avgWinCurrency: avgWinCurrency,
      avgLossCurrency: avgLossCurrency,
      avgWinPips: avgWinPips,
      avgLossPips: avgLossPips,
      bestTrade: best,
      worstTrade: worst,
      totalPips: totalPips,
      totalLots: totalLots,
      totalCommission: totalCommission,
      ahpr: ahpr,
      ghpr: ghpr,
      avgTradeLength: avgTradeLength,
    );
  }
}

/// Aggregate stats for a fixed period, used by the Periods Comparison
/// table (Today / This Week / This Month / This Year).
class PeriodStats {
  final String label;
  final double profit;
  final double pips;
  final double lots;
  final int trades;
  final double winRatePercent;
  final double gainPercent;

  const PeriodStats({
    required this.label,
    required this.profit,
    required this.pips,
    required this.lots,
    required this.trades,
    required this.winRatePercent,
    required this.gainPercent,
  });

  factory PeriodStats.compute(
    String label,
    List<Trade> closedTrades,
    DateTime start,
    double currentBalance,
  ) {
    final inPeriod = closedTrades.where((t) => !t.closeTime!.isBefore(start)).toList();
    final profit = inPeriod.fold<double>(0, (a, t) => a + t.profit);
    final pips = inPeriod.fold<double>(0, (a, t) => a + t.pips);
    final lots = inPeriod.fold<double>(0, (a, t) => a + t.lots);
    final wins = inPeriod.where((t) => t.profit > 0).length;
    final winRate = inPeriod.isEmpty ? 0.0 : (wins / inPeriod.length) * 100;
    // Balance before this period's profit was added, as an approximation
    // of the base for a gain% (assumes no deposits/withdrawals mid-period).
    final baseBalance = currentBalance - profit;
    final gainPercent = baseBalance == 0 ? 0.0 : (profit / baseBalance) * 100;

    return PeriodStats(
      label: label,
      profit: profit,
      pips: pips,
      lots: lots,
      trades: inPeriod.length,
      winRatePercent: winRate,
      gainPercent: gainPercent,
    );
  }

  static List<PeriodStats> buildComparison(List<Trade> trades, double currentBalance) {
    final closed = trades.where((t) => t.closeTime != null).toList();
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    final startOfWeek = startOfToday.subtract(Duration(days: now.weekday - 1));
    final startOfMonth = DateTime(now.year, now.month, 1);
    final startOfYear = DateTime(now.year, 1, 1);
    return [
      PeriodStats.compute('Today', closed, startOfToday, currentBalance),
      PeriodStats.compute('This Week', closed, startOfWeek, currentBalance),
      PeriodStats.compute('This Month', closed, startOfMonth, currentBalance),
      PeriodStats.compute('This Year', closed, startOfYear, currentBalance),
    ];
  }
}
