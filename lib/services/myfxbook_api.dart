import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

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

  /// TEMP DEBUG (see myfxbook_api.dart catch blocks): raw exception
  /// type/message behind [message], so we can see the real cause instead of
  /// the possibly-mis-categorized friendly text. Remove once the
  /// "tidak ada koneksi internet" mis-categorization bug is root-caused.
  final String? debugDetail;

  MyfxbookException(this.message, {this.isSessionError = false, this.debugDetail});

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
      : _client = client ?? _buildDefaultClient();

  /// Same as the plain `http.Client()` the code used before, except with a
  /// `badCertificateCallback` hook purely for diagnostics: it always still
  /// rejects the certificate (never weakens verification), but logs what
  /// was actually presented first. A "Hostname mismatch" error alone
  /// doesn't say what certificate the peer served instead - this does.
  static http.Client _buildDefaultClient() {
    final httpClient = HttpClient()
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        debugPrint(
          '[MyfxbookApi] TLS certificate REJECTED for $host:$port\n'
          'subject=${cert.subject}\n'
          'issuer=${cert.issuer}\n'
          'validity=${cert.startValidity} .. ${cert.endValidity}\n'
          'sha1=${cert.sha1}',
        );
        return false;
      };
    return IOClient(httpClient);
  }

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
      final detail = 'SocketException: ${e.message} '
          '(osError: ${e.osError}, address: ${e.address}, port: ${e.port})';
      debugPrint('[MyfxbookApi] $detail');
      final osMessage = (e.osError?.message ?? '').toLowerCase();
      if (osMessage.contains('permission denied')) {
        throw MyfxbookException(
          'Aplikasi tidak memiliki izin akses internet (INTERNET permission '
          'hilang dari APK ini). Install ulang APK terbaru dari tab Releases.',
          debugDetail: detail,
        );
      }
      // dart:io's HttpClient sometimes surfaces a TLS/certificate failure
      // during connection setup as a SocketException (with the raw
      // OpenSSL/BoringSSL error text in osError), rather than the dedicated
      // HandshakeException below - e.g. "CERTIFICATE_VERIFY_FAILED:
      // Hostname mismatch". Route that to an accurate message instead of
      // blaming the user's Wi-Fi/data on a device that plainly has working
      // internet (a browser loads myfxbook.com fine).
      const tlsKeywords = ['certificate', 'handshake', 'ssl', 'tls'];
      if (tlsKeywords.any(osMessage.contains)) {
        throw MyfxbookException(
          'Koneksi aman (SSL/TLS) ke Myfxbook gagal: sertifikat tidak valid '
          '(${e.osError?.message ?? 'unknown'}). Ini bukan masalah Wi-Fi/data '
          'seluler kamu - kemungkinan ada proxy, VPN, atau DNS di jaringan '
          'kamu yang mencegat koneksi HTTPS ke Myfxbook. Coba nonaktifkan '
          'VPN/proxy atau ganti jaringan, lalu coba lagi.',
          debugDetail: detail,
        );
      }
      throw MyfxbookException(
        'Tidak ada koneksi internet. Periksa Wi-Fi/data seluler kamu lalu coba lagi.',
        debugDetail: detail,
      );
    } on TimeoutException catch (e) {
      final detail = 'TimeoutException: $e';
      debugPrint('[MyfxbookApi] $detail');
      throw MyfxbookException(
        'Server Myfxbook tidak merespons (timeout). Coba lagi.',
        debugDetail: detail,
      );
    } on HandshakeException catch (e) {
      final detail = 'HandshakeException: $e';
      debugPrint('[MyfxbookApi] $detail');
      throw MyfxbookException(
        'Koneksi aman (SSL/TLS) ke Myfxbook gagal. Periksa tanggal & waktu perangkat, lalu coba lagi.',
        debugDetail: detail,
      );
    } on HttpException catch (e) {
      final detail = 'HttpException: $e';
      debugPrint('[MyfxbookApi] $detail');
      throw MyfxbookException('Gagal mengakses server Myfxbook.', debugDetail: detail);
    } catch (e, st) {
      final detail = '${e.runtimeType}: $e\n$st';
      debugPrint('[MyfxbookApi] Unhandled exception: $detail');
      throw MyfxbookException('Permintaan ke Myfxbook gagal: $e', debugDetail: detail);
    }

    if (response.statusCode != 200) {
      final detail = 'HTTP ${response.statusCode}\nBody: ${response.body}';
      debugPrint('[MyfxbookApi] $detail');
      throw MyfxbookException(
        'Myfxbook membalas dengan status ${response.statusCode}. Coba lagi nanti.',
        debugDetail: detail,
      );
    }

    Map<String, dynamic> body;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('unexpected root type');
      }
      body = decoded;
    } catch (e) {
      final detail = '${e.runtimeType}: $e\nBody: ${response.body}';
      debugPrint('[MyfxbookApi] JSON decode failed: $detail');
      throw MyfxbookException(
        'Terjadi kesalahan saat memproses data dari Myfxbook. Laporkan ke developer jika berulang.',
        debugDetail: detail,
      );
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
