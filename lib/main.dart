import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/account_data_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/local_storage.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'widgets/app_lock_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final storage = LocalStorage();
  await storage.init();

  final authService = AuthService();
  await authService.restoreSession();

  runApp(JurnalFxApp(storage: storage, authService: authService));
}

class JurnalFxApp extends StatelessWidget {
  final LocalStorage storage;
  final AuthService authService;

  const JurnalFxApp({super.key, required this.storage, required this.authService});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>.value(value: authService),
        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(storage),
        ),
        ChangeNotifierProvider<AccountDataProvider>(
          create: (_) => AccountDataProvider(auth: authService, storage: storage)
            ..loadFromCache(),
        ),
      ],
      child: Consumer<SettingsProvider>(
        builder: (context, settings, _) {
          return MaterialApp(
            title: 'JurnalFX',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode,
            home: const AppRoot(),
          );
        },
      ),
    );
  }
}

/// Switches between Login / (locked) Home based on auth + settings state,
/// and kicks off exactly one background refresh when a restored session
/// (from a previous app launch) is confirmed still valid.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  bool _refreshTriggered = false;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final settings = context.watch<SettingsProvider>();

    if (auth.isRestoring) {
      return const _SplashScreen();
    }

    if (!auth.isLoggedIn) {
      _refreshTriggered = false;
      return const LoginScreen();
    }

    if (!_refreshTriggered) {
      _refreshTriggered = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<AccountDataProvider>().refreshAll(silent: true);
      });
    }

    final home = const HomeShell();
    return settings.pinLockEnabled ? AppLockGate(child: home) : home;
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            gradient: AppColors.accentGradient,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.candlestick_chart_rounded, color: Colors.white, size: 36),
        ),
      ),
    );
  }
}
