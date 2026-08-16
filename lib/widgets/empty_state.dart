import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'technical_detail_toggle.dart';

/// Clear placeholder for "no data" / "failed to load" situations, always
/// paired with an actionable retry rather than a silent blank screen.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? debugDetail;

  const EmptyState({
    super.key,
    this.icon = Icons.inbox_outlined,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.debugDetail,
  });

  factory EmptyState.error({
    required String message,
    VoidCallback? onRetry,
    String? debugDetail,
  }) {
    return EmptyState(
      icon: Icons.cloud_off_rounded,
      title: 'Gagal memuat data',
      message: message,
      actionLabel: onRetry == null ? null : 'Coba lagi',
      onAction: onRetry,
      debugDetail: debugDetail,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = Theme.of(context).textTheme.bodySmall?.color ??
        AppColors.darkTextSecondary;
    final textPrimary = Theme.of(context).textTheme.bodyLarge?.color ??
        AppColors.darkTextPrimary;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: textSecondary),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                color: textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(color: textSecondary, fontSize: 13, height: 1.4),
              textAlign: TextAlign.center,
            ),
            if (debugDetail != null) TechnicalDetailToggle(detail: debugDetail!),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
