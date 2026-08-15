import 'parse_utils.dart';

enum TradeAction { buy, sell, unknown }

TradeAction _parseAction(dynamic value) {
  final s = asString(value).toLowerCase();
  if (s.contains('buy')) return TradeAction.buy;
  if (s.contains('sell')) return TradeAction.sell;
  return TradeAction.unknown;
}

/// A single trade, used for both closed history (`get-history.json`) and
/// open positions (`get-open-trades.json`). `closeTime`/`closePrice` are
/// null for still-open trades.
class Trade {
  final int? openTimeIndex;
  final DateTime? openTime;
  final DateTime? closeTime;
  final String symbol;
  final TradeAction action;
  final String sizingType;
  final double lots;
  final double openPrice;
  final double? closePrice;
  final double tp;
  final double sl;
  final String comment;
  final double pips;
  final double profit;
  final double interest;
  final double commission;
  final double swap;

  const Trade({
    this.openTimeIndex,
    required this.openTime,
    required this.closeTime,
    required this.symbol,
    required this.action,
    required this.sizingType,
    required this.lots,
    required this.openPrice,
    required this.closePrice,
    required this.tp,
    required this.sl,
    required this.comment,
    required this.pips,
    required this.profit,
    required this.interest,
    required this.commission,
    required this.swap,
  });

  bool get isOpen => closeTime == null;
  bool get isWin => profit > 0;

  factory Trade.fromJson(Map<String, dynamic> json) {
    final sizing = json['sizing'];
    final lots = sizing is Map ? asDouble(sizing['value']) : asDouble(json['sizing']);
    final sizingType = sizing is Map ? asString(sizing['type'], 'Lots') : 'Lots';
    return Trade(
      openTime: asDateTime(json['openTime']),
      closeTime: asDateTime(json['closeTime']),
      symbol: asString(json['symbol']),
      action: _parseAction(json['action']),
      sizingType: sizingType,
      lots: lots,
      openPrice: asDouble(json['openPrice']),
      closePrice: json['closePrice'] == null ? null : asDouble(json['closePrice']),
      tp: asDouble(json['tp']),
      sl: asDouble(json['sl']),
      comment: asString(json['comment']),
      pips: asDouble(json['pips']),
      profit: asDouble(json['profit']),
      interest: asDouble(json['interest']),
      commission: asDouble(json['commission']),
      swap: asDouble(json['swap']),
    );
  }

  Map<String, dynamic> toJson() => {
        'openTime': openTime?.toIso8601String(),
        'closeTime': closeTime?.toIso8601String(),
        'symbol': symbol,
        'action': action == TradeAction.buy ? 'Buy' : (action == TradeAction.sell ? 'Sell' : ''),
        'sizing': {'type': sizingType, 'value': lots},
        'openPrice': openPrice,
        'closePrice': closePrice,
        'tp': tp,
        'sl': sl,
        'comment': comment,
        'pips': pips,
        'profit': profit,
        'interest': interest,
        'commission': commission,
        'swap': swap,
      };

  factory Trade.fromCache(Map<dynamic, dynamic> json) =>
      Trade.fromJson(Map<String, dynamic>.from(json));
}
