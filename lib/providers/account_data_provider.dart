import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../models/account.dart';
import '../models/daily_data.dart';
import '../models/trade.dart';
import '../services/auth_service.dart';
import '../services/local_storage.dart';
import '../services/myfxbook_api.dart';

/// Central place for "the data behind the app": the account list, the
/// selected account, and everything derived from it (history, open
/// trades, daily P/L). Screens read from here instead of calling the API
/// directly, so refresh/cache/error handling only lives in one place.
class AccountDataProvider extends ChangeNotifier {
  final AuthService auth;
  final LocalStorage storage;
  static final _dateFmt = DateFormat('yyyy-MM-dd');

  AccountDataProvider({required this.auth, required this.storage});

  List<Account> accounts = [];
  Account? selectedAccount;
  List<Trade> history = [];
  List<Trade> openTrades = [];
  List<DailyData> dailyData = [];

  bool loadingAccounts = false;
  bool loadingDetails = false;
  String? accountsError;
  String? accountsErrorDetail;
  String? detailsError;
  String? detailsErrorDetail;
  DateTime? lastSynced;

  /// Loads whatever is cached on disk immediately (works offline), before
  /// any network call is attempted.
  void loadFromCache() {
    accounts = storage.loadAccounts();
    final savedId = storage.selectedAccountId;
    if (accounts.isNotEmpty) {
      selectedAccount = accounts.firstWhere(
        (a) => a.id == savedId,
        orElse: () => accounts.first,
      );
    }
    if (selectedAccount != null) {
      _loadSelectedFromCache();
    }
    notifyListeners();
  }

  void _loadSelectedFromCache() {
    final id = selectedAccount!.id;
    history = storage.loadHistory(id);
    openTrades = storage.loadOpenTrades(id);
    dailyData = storage.loadDailyData(id);
    lastSynced = storage.lastSyncFor(id);
  }

  Future<void> refreshAccounts({bool silent = false}) async {
    if (!silent) loadingAccounts = true;
    accountsError = null;
    accountsErrorDetail = null;
    notifyListeners();
    try {
      final fetched = await auth.callAuthenticated((s) => auth.api.getMyAccounts(s));
      accounts = fetched;
      await storage.saveAccounts(fetched);
      if (accounts.isNotEmpty) {
        final savedId = storage.selectedAccountId;
        final match = accounts.where((a) => a.id == savedId);
        selectedAccount = match.isNotEmpty ? match.first : accounts.first;
        await storage.setSelectedAccountId(selectedAccount!.id);
        _loadSelectedFromCache();
      }
    } on MyfxbookException catch (e) {
      accountsError = e.message;
      accountsErrorDetail = e.debugDetail;
    } catch (e) {
      accountsError = 'Gagal memuat akun: $e';
    } finally {
      loadingAccounts = false;
      notifyListeners();
    }
  }

  Future<void> selectAccount(Account account) async {
    if (selectedAccount?.id == account.id) return;
    selectedAccount = account;
    await storage.setSelectedAccountId(account.id);
    _loadSelectedFromCache();
    notifyListeners();
    await refreshDetails();
  }

  Future<void> refreshDetails({bool silent = false}) async {
    final account = selectedAccount;
    if (account == null) return;
    if (!silent) loadingDetails = true;
    detailsError = null;
    detailsErrorDetail = null;
    notifyListeners();
    try {
      final start = account.firstTradeDate ??
          account.creationDate ??
          DateTime.now().subtract(const Duration(days: 730));
      final results = await Future.wait([
        auth.callAuthenticated((s) => auth.api.getHistory(s, account.id)),
        auth.callAuthenticated((s) => auth.api.getOpenTrades(s, account.id)),
        auth.callAuthenticated(
          (s) => auth.api.getDataDaily(
            s,
            account.id,
            _dateFmt.format(start),
            _dateFmt.format(DateTime.now()),
          ),
        ),
      ]);
      history = results[0] as List<Trade>;
      openTrades = results[1] as List<Trade>;
      dailyData = results[2] as List<DailyData>;
      await storage.saveHistory(account.id, history);
      await storage.saveOpenTrades(account.id, openTrades);
      await storage.saveDailyData(account.id, dailyData);
      lastSynced = DateTime.now();
    } on MyfxbookException catch (e) {
      detailsError = e.message;
      detailsErrorDetail = e.debugDetail;
    } catch (e) {
      detailsError = 'Gagal memuat data akun: $e';
    } finally {
      loadingDetails = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll({bool silent = false}) async {
    await refreshAccounts(silent: silent);
    await refreshDetails(silent: silent);
  }

  void clear() {
    accounts = [];
    selectedAccount = null;
    history = [];
    openTrades = [];
    dailyData = [];
    accountsError = null;
    accountsErrorDetail = null;
    detailsError = null;
    detailsErrorDetail = null;
    notifyListeners();
  }
}
