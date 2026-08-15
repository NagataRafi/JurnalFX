import 'parse_utils.dart';

/// One day of account performance, from `get-data-daily.json`.
/// Used for the equity growth chart and the profit calendar.
class DailyData {
  final DateTime date;
  final double balance;
  final double pips;
  final double lots;
  final double floatingPL;
  final double profit;
  final double growthEquity;
  final double floatingPips;

  const DailyData({
    required this.date,
    required this.balance,
    required this.pips,
    required this.lots,
    required this.floatingPL,
    required this.profit,
    required this.growthEquity,
    required this.floatingPips,
  });

  factory DailyData.fromJson(Map<String, dynamic> json) {
    return DailyData(
      date: asDateTime(json['date']) ?? DateTime.now(),
      balance: asDouble(json['balance']),
      pips: asDouble(json['pips']),
      lots: asDouble(json['lots']),
      floatingPL: asDouble(json['floatingPL']),
      profit: asDouble(json['profit']),
      growthEquity: asDouble(json['growthEquity']),
      floatingPips: asDouble(json['floatingPips']),
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'balance': balance,
        'pips': pips,
        'lots': lots,
        'floatingPL': floatingPL,
        'profit': profit,
        'growthEquity': growthEquity,
        'floatingPips': floatingPips,
      };

  factory DailyData.fromCache(Map<dynamic, dynamic> json) =>
      DailyData.fromJson(Map<String, dynamic>.from(json));
}
