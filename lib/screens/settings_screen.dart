import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';

import '../providers/account_data_provider.dart';
import '../providers/settings_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar akun?'),
        content: const Text(
          'Kamu perlu login kembali dengan email & password Myfxbook untuk '
          'melihat jurnal trading ini lagi. Data cache di perangkat akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar', style: TextStyle(color: AppColors.loss)),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<AccountDataProvider>().clear();
    await context.read<AuthService>().logout();
  }

  Future<void> _togglePinLock(BuildContext context, bool enable) async {
    final settings = context.read<SettingsProvider>();
    if (!enable) {
      await settings.setPinLockEnabled(false);
      return;
    }
    final supported = await LocalAuthentication().isDeviceSupported();
    if (!supported) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perangkat ini tidak mendukung kunci PIN/biometrik.'),
          ),
        );
      }
      return;
    }
    await settings.setPinLockEnabled(true);
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final auth = context.watch<AuthService>();
    final textPrimary = Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    gradient: AppColors.accentGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_outline, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Akun Myfxbook', style: AppTextStyles.label(AppColors.neutral)),
                      const SizedBox(height: 2),
                      Text(
                        auth.email ?? '-',
                        style: TextStyle(fontWeight: FontWeight.w600, color: textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Tampilan', style: AppTextStyles.sectionTitle(textPrimary)),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Dark Mode'),
                subtitle: const Text('Direkomendasikan untuk mengurangi eye strain'),
                value: settings.isDark,
                onChanged: (v) => settings.toggleTheme(v),
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('Format Angka'),
                subtitle: Text(settings.numberLocale == 'id'
                    ? 'Indonesia (1.234.567,89)'
                    : 'Internasional (1,234,567.89)'),
                trailing: DropdownButton<String>(
                  value: settings.numberLocale,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'id', child: Text('ID')),
                    DropdownMenuItem(value: 'us', child: Text('US')),
                  ],
                  onChanged: (v) {
                    if (v != null) settings.setNumberLocale(v);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            'Nilai finansial selalu memakai mata uang asli akun Myfxbook kamu; '
            'pilihan di atas hanya mengubah gaya pemisah ribuan/desimal, bukan '
            'nilai tukar mata uang.',
            style: AppTextStyles.label(AppColors.neutral),
          ),
        ),
        const SizedBox(height: 20),
        Text('Keamanan', style: AppTextStyles.sectionTitle(textPrimary)),
        const SizedBox(height: 8),
        Card(
          child: SwitchListTile(
            title: const Text('Kunci Aplikasi (PIN/Fingerprint)'),
            subtitle: const Text('Minta autentikasi perangkat setiap kali app dibuka'),
            value: settings.pinLockEnabled,
            onChanged: (v) => _togglePinLock(context, v),
          ),
        ),
        const SizedBox(height: 20),
        Text('Lainnya', style: AppTextStyles.sectionTitle(textPrimary)),
        const SizedBox(height: 8),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: AppColors.loss),
            title: const Text('Keluar', style: TextStyle(color: AppColors.loss)),
            onTap: () => _confirmLogout(context),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'JurnalFX · data dari Myfxbook API resmi & publik',
            style: AppTextStyles.label(AppColors.neutral),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}
