import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/account_data_provider.dart';
import '../providers/settings_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/equity_chart.dart';
import '../widgets/loading_skeleton.dart';
import '../widgets/stat_card.dart';
import '../widgets/technical_detail_toggle.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AccountDataProvider>();
    final settings = context.watch<SettingsProvider>();

    if (data.accounts.isEmpty && data.loadingAccounts) {
      return const DashboardSkeleton();
    }

    if (data.accounts.isEmpty) {
      return EmptyState.error(
        message: data.accountsError ??
            'Belum ada akun trading yang terhubung ke Myfxbook kamu.',
        onRetry: () => data.refreshAccounts(),
        debugDetail: data.accountsErrorDetail,
      );
    }

    final account = data.selectedAccount!;
    final locale = settings.numberLocale;

    return RefreshIndicator(
      onRefresh: () => data.refreshAll(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (data.detailsError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _ErrorBanner(
                message: data.detailsError!,
                debugDetail: data.detailsErrorDetail,
              ),
            ),
          if (data.lastSynced != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                'Terakhir sinkron: ${Formatters.dateTime(data.lastSynced)}',
                style: AppTextStyles.label(AppColors.neutral),
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Balance', style: AppTextStyles.label(AppColors.neutral)),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.currency(account.balance, account.currency, locale),
                    style: AppTextStyles.figureLarge(
                      Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _InlineStat(
                        label: 'Equity',
                        value: Formatters.currency(account.equity, account.currency, locale),
                      ),
                      const SizedBox(width: 20),
                      _InlineStat(
                        label: 'Gain',
                        value: Formatters.percent(account.gain),
                        color: account.gain >= 0 ? AppColors.profit : AppColors.loss,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.65,
            children: [
              StatCard.signed(
                label: 'Daily',
                numericValue: account.daily,
                formattedValue: Formatters.percent(account.daily),
                icon: Icons.today_outlined,
              ),
              StatCard.signed(
                label: 'Monthly',
                numericValue: account.monthly,
                formattedValue: Formatters.percent(account.monthly),
                icon: Icons.calendar_month_outlined,
              ),
              StatCard(
                label: 'Drawdown',
                value: Formatters.percent(-account.drawdown.abs()),
                tone: StatTone.loss,
                icon: Icons.trending_down_rounded,
              ),
              StatCard.signed(
                label: 'Profit',
                numericValue: account.profit,
                formattedValue: Formatters.currency(account.profit, account.currency, locale),
                icon: Icons.attach_money_rounded,
              ),
              StatCard(
                label: 'Deposits',
                value: Formatters.currency(account.deposits, account.currency, locale),
                icon: Icons.arrow_downward_rounded,
              ),
              StatCard(
                label: 'Withdrawals',
                value: Formatters.currency(account.withdrawals, account.currency, locale),
                icon: Icons.arrow_upward_rounded,
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Equity Growth', style: AppTextStyles.sectionTitle(
            Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white,
          )),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: data.loadingDetails && data.dailyData.isEmpty
                  ? const SizedBox(
                      height: 220, child: Center(child: CircularProgressIndicator()))
                  : EquityChart(data: data.dailyData),
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _InlineStat({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label(AppColors.neutral)),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTextStyles.figureSmall(
            color ?? (Theme.of(context).textTheme.bodyLarge?.color ?? Colors.white),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final String? debugDetail;

  const _ErrorBanner({required this.message, this.debugDetail});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.loss.withOpacity(0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.loss.withOpacity(0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.wifi_off_rounded, color: AppColors.loss, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$message Menampilkan data cache terakhir.',
                  style: const TextStyle(color: AppColors.loss, fontSize: 12.5),
                ),
                if (debugDetail != null) TechnicalDetailToggle(detail: debugDetail!),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
