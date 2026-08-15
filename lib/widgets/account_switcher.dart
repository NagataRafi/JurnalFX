import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/account.dart';
import '../providers/account_data_provider.dart';
import '../theme/app_colors.dart';

/// App-bar dropdown for switching between the user's Myfxbook accounts.
/// Renders as a plain title when the user only has one account.
class AccountSwitcher extends StatelessWidget {
  const AccountSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final data = context.watch<AccountDataProvider>();
    final accounts = data.accounts;
    final selected = data.selectedAccount;

    if (accounts.isEmpty || selected == null) {
      return const Text('JurnalFX');
    }

    if (accounts.length == 1) {
      return Text(selected.name.isEmpty ? 'JurnalFX' : selected.name);
    }

    return PopupMenuButton<Account>(
      initialValue: selected,
      onSelected: (account) => context.read<AccountDataProvider>().selectAccount(account),
      itemBuilder: (context) => [
        for (final account in accounts)
          PopupMenuItem(
            value: account,
            child: Row(
              children: [
                Icon(
                  account.id == selected.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                  color: AppColors.accentBlue,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(account.name, overflow: TextOverflow.ellipsis),
                      Text(
                        '${account.currency}${account.demo ? ' · Demo' : ''}',
                        style: const TextStyle(fontSize: 11, color: AppColors.neutral),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              selected.name.isEmpty ? 'JurnalFX' : selected.name,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.expand_more, size: 20),
        ],
      ),
    );
  }
}
