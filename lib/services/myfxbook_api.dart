import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/account.dart';
import '../models/daily_data.dart';
import '../models/trade.dart';

/// Thrown for any failure talking to the Myfxbook API: network errors,
/// Myfxbook returning `error: true`, or an unexpected payload shape.
class MyfxbookException implements Exception {
  final String message;

  /// True when the failure looks like an expired/invalid session, so the
  /// caller (AuthService) knows it should transparently re-login and retry
  /// instead of surfacing an error to the user.
  final bool isSessionError;

  MyfxbookException(this.message, {this.isSessionError = false});

  @override
  String toString() => message;
}

/// Thin client for the public Myfxbook REST API
/// (https://www.myfxbook.com/api). Stateless: callers pass the session
/// token on every call after login.
class MyfxbookApi {
  static const _baseHost = 'www.myfxbook.com';
  static const _basePath = '/api';

  // Some networks/devices block requests with no browser-like User-Agent.
  static const Map<String, String> _headers = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 13; Mobile) JurnalFX/1.0 (+https://github.com/NagataRafi/JurnalFX)',
    'Accept': 'application/json',
  };

  final http.Client _client;
  final Duration timeout;

  MyfxbookApi({http.Client? client, this.timeout = const Duration(seconds: 20)})
      : _client = client ?? http.Client();

  Future<Map<String, dynamic>> _get(
    String endpoint,
    Map<String, String> params,
  ) async {
    final uri = Uri.https(_baseHost, '$_basePath/$endpoint', params);
    http.Response response;
    try {
      response = await _client.get(uri, headers: _headers).timeout(timeout);
    } on SocketException catch (e) {
      // When the app doesn't hold android.permission.INTERNET, the socket()
      // syscall itself fails with EACCES and dart:io surfaces it here as
      // "OS Error: Permission denied" - distinguish that from a genuine
      // "no network" condition (DNS/host lookup/connection refused) so the
      // message actually points at the real cause instead of blaming the
      // user's Wi-Fi.
      final osMessage = (e.osError?.message ?? '').toLowerCase();
      if (osMessage.contains('permission denied')) {
        throw MyfxbookException(
          'Aplikasi tidak memiliki izin akses internet (INTERNET permission '
          'hilang dari APK ini). Install ulang APK terbaru dari tab Releases.',
        );
      }
      throw MyfxbookException(
        'Tidak ada koneksi internet. Periksa Wi-Fi/data seluler kamu lalu coba lagi.',
      );
    } on TimeoutException {
      throw MyfxbookException('Server Myfxbook tidak merespons (timeout). Coba lagi.');
    } on HandshakeException {
      throw MyfxbookException(
        'Koneksi aman (SSL/TLS) ke Myfxbook gagal. Periksa tanggal & waktu perangkat, lalu coba lagi.',
      );
    } on HttpException {
      throw MyfxbookException('Gagal mengakses server Myfxbook.');
    } catch (e) {
      throw MyfxbookException('Permintaan ke Myfxbook gagal: $e');
    }

    if (response.statusCode != 200) {
      throw MyfxbookException(
        'Myfxbook membalas dengan status ${response.statusCode}. Coba lagi nanti.',
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('unexpected root type');
      }
      body = decoded;
    } catch (_) {
      throw MyfxbookException('Terjadi kesalahan saat memproses data dari Myfxbook. Laporkan ke developer jika berulang.');
    }

    if (body['error'] == true) {
      final message = body['message']?.toString() ?? 'Terjadi kesalahan pada Myfxbook API.';
      final lower = message.toLowerCase();
      final isSessionError = lower.contains('session') ||
          lower.contains('login') ||
          lower.contains('logged in');
      throw MyfxbookException(message, isSessionError: isSessionError);
    }

    return body;
  }

  /// Logs in with the user's Myfxbook account email/password (NOT their
  /// MT4/MT5 broker password) and returns the session token.
  Future<String> login(String email, String password) async {
    final body = await _get('login.json', {
      'email': email,
      'password': password,
    });
    final session = body['session']?.toString();
    if (session == null || session.isEmpty) {
      throw MyfxbookException('Login berhasil tapi session tidak diterima.');
    }
    return session;
  }

  Future<void> logout(String session) async {
    try {
      await _get('logout.json', {'session': session});
    } on MyfxbookException {
      // Best-effort: local session is cleared regardless by the caller.
    }
  }

  Future<List<Account>> getMyAccounts(String session) async {
    final body = await _get('get-my-accounts.json', {'session': session});
    final list = (body['accounts'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => Account.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<Trade>> getOpenTrades(String session, int accountId) async {
    final body = await _get('get-open-trades.json', {
      'session': session,
      'id': '$accountId',
    });
    final list = (body['openTrades'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => Trade.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<Trade>> getHistory(String session, int accountId) async {
    final body = await _get('get-history.json', {
      'session': session,
      'id': '$accountId',
    });
    final list = (body['history'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => Trade.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// [start]/[end] must be `yyyy-MM-dd`.
  Future<List<DailyData>> getDataDaily(
    String session,
    int accountId,
    String start,
    String end,
  ) async {
    final body = await _get('get-data-daily.json', {
      'session': session,
      'id': '$accountId',
      'start': start,
      'end': end,
    });
    final list = (body['dataDaily'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => DailyData.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  void dispose() => _client.close();
}
