import 'package:hive_flutter/hive_flutter.dart';

import '../models/account.dart';
import '../models/daily_data.dart';
import '../models/trade.dart';

/// Offline-first local cache. Everything pulled from Myfxbook is mirrored
/// here so the app still has something to show with no internet, and so
/// screens can render instantly while a background refresh runs.
///
/// Backed by Hive (pure Dart, no native SQL binaries to bundle), storing
/// plain JSON-ish maps rather than generated TypeAdapters to keep the
/// model layer free of build_runner codegen.
class LocalStorage {
  static const _cacheBoxName = 'jurnalfx_cache';
  static const _settingsBoxName = 'jurnalfx_settings';

  late final Box _cache;
  late final Box _settings;
  bool _ready = false;

  Future<void> init() async {
    if (_ready) return;
    await Hive.initFlutter();
    _cache = await Hive.openBox(_cacheBoxName);
    _settings = await Hive.openBox(_settingsBoxName);
    _ready = true;
  }

  // ---------------------------------------------------------------------
  // Accounts
  // ---------------------------------------------------------------------

  Future<void> saveAccounts(List<Account> accounts) async {
    await _cache.put('accounts', accounts.map((a) => a.toJson()).toList());
    await _cache.put('accounts_syncedAt', DateTime.now().toIso8601String());
  }

  List<Account> loadAccounts() {
    final raw = _cache.get('accounts') as List?;
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((e) => Account.fromCache(e))
        .toList();
  }

  DateTime? accountsSyncedAt() {
    final raw = _cache.get('accounts_syncedAt') as String?;
    return raw == null ? null : DateTime.tryParse(raw);
  }

  // ---------------------------------------------------------------------
  // Trade history / open trades (per account)
  // ---------------------------------------------------------------------

  Future<void> saveHistory(int accountId, List<Trade> trades) async {
    await _cache.put(
      'history_$accountId',
      trades.map((t) => t.toJson()).toList(),
    );
    await _cache.put(
      'history_${accountId}_syncedAt',
      DateTime.now().toIso8601String(),
    );
  }

  List<Trade> loadHistory(int accountId) {
    final raw = _cache.get('history_$accountId') as List?;
    if (raw == null) return [];
    return raw.whereType<Map>().map((e) => Trade.fromCache(e)).toList();
  }

  Future<void> saveOpenTrades(int accountId, List<Trade> trades) async {
    await _cache.put(
      'open_$accountId',
      trades.map((t) => t.toJson()).toList(),
    );
  }

  List<Trade> loadOpenTrades(int accountId) {
    final raw = _cache.get('open_$accountId') as List?;
    if (raw == null) return [];
    return raw.whereType<Map>().map((e) => Trade.fromCache(e)).toList();
  }

  // ---------------------------------------------------------------------
  // Daily data (equity growth chart + profit calendar)
  // ---------------------------------------------------------------------

  Future<void> saveDailyData(int accountId, List<DailyData> data) async {
    await _cache.put(
      'daily_$accountId',
      data.map((d) => d.toJson()).toList(),
    );
    await _cache.put(
      'daily_${accountId}_syncedAt',
      DateTime.now().toIso8601String(),
    );
  }

  List<DailyData> loadDailyData(int accountId) {
    final raw = _cache.get('daily_$accountId') as List?;
    if (raw == null) return [];
    return raw.whereType<Map>().map((e) => DailyData.fromCache(e)).toList();
  }

  DateTime? lastSyncFor(int accountId) {
    final raw = _cache.get('daily_${accountId}_syncedAt') as String?;
    return raw == null ? null : DateTime.tryParse(raw);
  }

  // ---------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------

  String get themeMode => _settings.get('themeMode', defaultValue: 'dark') as String;
  Future<void> setThemeMode(String mode) => _settings.put('themeMode', mode);

  /// Number-formatting locale for financial figures ('id' or 'us'). This
  /// changes thousand/decimal separators only — it does not convert the
  /// account's actual currency, which always comes straight from Myfxbook.
  String get numberLocale => _settings.get('numberLocale', defaultValue: 'id') as String;
  Future<void> setNumberLocale(String locale) => _settings.put('numberLocale', locale);

  int? get selectedAccountId => _settings.get('selectedAccountId') as int?;
  Future<void> setSelectedAccountId(int id) => _settings.put('selectedAccountId', id);

  bool get pinLockEnabled => _settings.get('pinLockEnabled', defaultValue: false) as bool;
  Future<void> setPinLockEnabled(bool enabled) => _settings.put('pinLockEnabled', enabled);

  Future<void> clearAll() async {
    await _cache.clear();
  }
}
