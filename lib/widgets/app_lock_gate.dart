import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

import '../theme/app_colors.dart';

/// Wraps [child] behind a PIN/biometric prompt when the user has enabled
/// app-lock in Settings. Unlocking is per app-launch (not per-screen), so
/// once unlocked it stays unlocked until the app process restarts.
class AppLockGate extends StatefulWidget {
  final Widget child;

  const AppLockGate({super.key, required this.child});

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  final _localAuth = LocalAuthentication();
  bool _unlocked = false;
  bool _checking = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  Future<void> _authenticate() async {
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) {
        // Device has no PIN/biometric hardware configured: don't block
        // access to the app entirely, just let the user in.
        setState(() {
          _unlocked = true;
          _checking = false;
        });
        return;
      }
      final ok = await _localAuth.authenticate(
        localizedReason: 'Buka kunci JurnalFX',
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: false),
      );
      setState(() {
        _unlocked = ok;
        _checking = false;
        if (!ok) _error = 'Autentikasi dibatalkan.';
      });
    } catch (e) {
      setState(() {
        _checking = false;
        _error = 'Gagal membuka kunci: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_unlocked) return widget.child;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  gradient: AppColors.accentGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_outline_rounded, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 20),
              Text('JurnalFX Terkunci', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.loss, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
              ElevatedButton.icon(
                onPressed: _checking ? null : _authenticate,
                icon: _checking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.fingerprint_rounded),
                label: Text(_checking ? 'Memeriksa...' : 'Buka Kunci'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
