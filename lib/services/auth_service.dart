import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'myfxbook_api.dart';

/// Handles Myfxbook login/session lifecycle.
///
/// The session token is what every other API call needs, and it can expire
/// before its nominal ~1 month lifetime. Rather than making every screen
/// handle that, [callAuthenticated] wraps a single API call and
/// transparently re-logs-in (using the credentials that were entered at
/// login time) once if the call fails with a session-shaped error.
///
/// Credentials and the session token live only in [FlutterSecureStorage]
/// (OS keystore/keychain-backed), never in Hive or SharedPreferences.
class AuthService extends ChangeNotifier {
  static const _kSession = 'myfxbook_session';
  static const _kEmail = 'myfxbook_email';
  static const _kPassword = 'myfxbook_password';

  final MyfxbookApi api;
  final FlutterSecureStorage _secureStorage;

  AuthService({MyfxbookApi? api, FlutterSecureStorage? secureStorage})
      : api = api ?? MyfxbookApi(),
        _secureStorage = secureStorage ?? const FlutterSecureStorage();

  String? _session;
  String? _email;
  bool _restoring = true;

  bool get isLoggedIn => _session != null;
  bool get isRestoring => _restoring;
  String? get email => _email;
  String? get session => _session;

  /// Reads any previously-saved session on app startup so the user isn't
  /// forced to log in again every launch.
  Future<void> restoreSession() async {
    _restoring = true;
    notifyListeners();
    try {
      _session = await _secureStorage.read(key: _kSession);
      _email = await _secureStorage.read(key: _kEmail);
    } catch (_) {
      _session = null;
    }
    _restoring = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    final session = await api.login(email, password);
    _session = session;
    _email = email;
    await _secureStorage.write(key: _kSession, value: session);
    await _secureStorage.write(key: _kEmail, value: email);
    await _secureStorage.write(key: _kPassword, value: password);
    notifyListeners();
  }

  Future<void> logout() async {
    if (_session != null) {
      await api.logout(_session!);
    }
    _session = null;
    _email = null;
    await _secureStorage.delete(key: _kSession);
    await _secureStorage.delete(key: _kEmail);
    await _secureStorage.delete(key: _kPassword);
    notifyListeners();
  }

  Future<bool> _reLogin() async {
    final email = await _secureStorage.read(key: _kEmail);
    final password = await _secureStorage.read(key: _kPassword);
    if (email == null || password == null) return false;
    try {
      final session = await api.login(email, password);
      _session = session;
      _email = email;
      await _secureStorage.write(key: _kSession, value: session);
      notifyListeners();
      return true;
    } on MyfxbookException {
      return false;
    }
  }

  /// Runs [action] with the current session, retrying once with a fresh
  /// session if Myfxbook reports it as expired/invalid.
  Future<T> callAuthenticated<T>(
    Future<T> Function(String session) action,
  ) async {
    if (_session == null) {
      final restored = await _reLogin();
      if (!restored) {
        throw MyfxbookException('Sesi tidak ditemukan. Silakan login ulang.');
      }
    }
    try {
      return await action(_session!);
    } on MyfxbookException catch (e) {
      if (!e.isSessionError) rethrow;
      final relogged = await _reLogin();
      if (!relogged) {
        _session = null;
        notifyListeners();
        rethrow;
      }
      return action(_session!);
    }
  }
}
