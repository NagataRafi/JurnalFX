import 'parse_utils.dart';

/// A Myfxbook trading account, as returned by `get-my-accounts.json`.
class Account {
  final int id;
  final String name;
  final String description;
  final double gain;
  final double absGain;
  final double daily;
  final double monthly;
  final double withdrawals;
  final double deposits;
  final double interest;
  final double profit;
  final double balance;
  final double drawdown;
  final double equity;
  final double equityPercent;
  final bool demo;
  final String currency;
  final double profitFactor;
  final double pips;
  final DateTime? lastUpdateDate;
  final DateTime? creationDate;
  final DateTime? firstTradeDate;
  final double tracking;
  final int views;
  final double commission;
  final String invitationUrl;
  final String serverName;

  const Account({
    required this.id,
    required this.name,
    required this.description,
    required this.gain,
    required this.absGain,
    required this.daily,
    required this.monthly,
    required this.withdrawals,
    required this.deposits,
    required this.interest,
    required this.profit,
    required this.balance,
    required this.drawdown,
    required this.equity,
    required this.equityPercent,
    required this.demo,
    required this.currency,
    required this.profitFactor,
    required this.pips,
    required this.lastUpdateDate,
    required this.creationDate,
    required this.firstTradeDate,
    required this.tracking,
    required this.views,
    required this.commission,
    required this.invitationUrl,
    required this.serverName,
  });

  factory Account.fromJson(Map<String, dynamic> json) {
    final server = json['server'];
    return Account(
      id: asInt(json['id']),
      name: asString(json['name'], 'Account'),
      description: asString(json['description']),
      gain: asDouble(json['gain']),
      absGain: asDouble(json['absGain']),
      daily: asDouble(json['daily']),
      monthly: asDouble(json['monthly']),
      withdrawals: asDouble(json['withdrawals']),
      deposits: asDouble(json['deposits']),
      interest: asDouble(json['interest']),
      profit: asDouble(json['profit']),
      balance: asDouble(json['balance']),
      drawdown: asDouble(json['drawdown']),
      equity: asDouble(json['equity']),
      equityPercent: asDouble(json['equityPercent']),
      demo: asBool(json['demo']),
      currency: asString(json['currency'], 'USD'),
      profitFactor: asDouble(json['profitFactor']),
      pips: asDouble(json['pips']),
      lastUpdateDate: asDateTime(json['lastUpdateDate']),
      creationDate: asDateTime(json['creationDate']),
      firstTradeDate: asDateTime(json['firstTradeDate']),
      tracking: asDouble(json['tracking']),
      views: asInt(json['views']),
      commission: asDouble(json['commission']),
      invitationUrl: asString(json['invitationUrl']),
      serverName: server is Map ? asString(server['name']) : asString(json['serverName']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'gain': gain,
        'absGain': absGain,
        'daily': daily,
        'monthly': monthly,
        'withdrawals': withdrawals,
        'deposits': deposits,
        'interest': interest,
        'profit': profit,
        'balance': balance,
        'drawdown': drawdown,
        'equity': equity,
        'equityPercent': equityPercent,
        'demo': demo,
        'currency': currency,
        'profitFactor': profitFactor,
        'pips': pips,
        'lastUpdateDate': lastUpdateDate?.toIso8601String(),
        'creationDate': creationDate?.toIso8601String(),
        'firstTradeDate': firstTradeDate?.toIso8601String(),
        'tracking': tracking,
        'views': views,
        'commission': commission,
        'invitationUrl': invitationUrl,
        'serverName': serverName,
      };

  factory Account.fromCache(Map<dynamic, dynamic> json) =>
      Account.fromJson(Map<String, dynamic>.from(json));
}
