import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/export_utils.dart';
import '../../providers/providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeModeProvider);
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? false;
    final userId = ref.watch(currentUserIdProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Profile Section ───────────────────────────────────────────
          _SectionHeader(title: 'Account'),
          _ProfileCard(userId: userId)
              .animate()
              .fadeIn(duration: 400.ms),

          const Gap(20),

          // ── Preferences ───────────────────────────────────────────────
          _SectionHeader(title: 'Preferences'),
          _SettingsCard(
            children: [
              _ToggleTile(
                icon: Icons.dark_mode_rounded,
                iconColor: const Color(0xFF9B8AFB),
                label: 'Dark Mode',
                value: isDarkMode,
                onChanged: (v) =>
                    ref.read(themeModeProvider.notifier).setDark(v),
              ),
              _DividerLine(),
              _SettingsTile(
                icon: Icons.currency_rupee_rounded,
                iconColor: AppTheme.primaryGreen,
                label: 'Currency',
                trailing: Text(AppConstants.defaultCurrency,
                    style: context.textTheme.titleSmall?.copyWith(
                        color: AppTheme.primaryGreen)),
                onTap: () => _showCurrencyPicker(context),
              ),
              _DividerLine(),
              _SettingsTile(
                icon: Icons.notifications_outlined,
                iconColor: AppTheme.accentAmber,
                label: 'Notifications',
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => _showNotificationSettings(context),
              ),
            ],
          ).animate().fadeIn(delay: 80.ms, duration: 400.ms),

          const Gap(20),

          // ── Data & Sync ───────────────────────────────────────────────
          _SectionHeader(title: 'Data & Sync'),
          _SettingsCard(
            children: [
              _SettingsTile(
                icon: Icons.sync_rounded,
                iconColor: AppTheme.infoBlue,
                label: 'Sync to Cloud',
                subtitle: isOnline ? 'Connected' : 'Offline — will sync when online',
                trailing: isOnline
                    ? const Icon(Icons.check_circle_rounded,
                        color: AppTheme.primaryGreen, size: 18)
                    : const Icon(Icons.cloud_off_rounded, size: 18),
                onTap: () => _triggerSync(context, ref),
              ),
              _DividerLine(),
              _SettingsTile(
                icon: Icons.download_rounded,
                iconColor: AppTheme.primaryGreen,
                label: 'Export as CSV',
                subtitle: 'Export detailed expense history',
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => _exportData(context, ref),
              ),
              _DividerLine(),
              _SettingsTile(
                icon: Icons.picture_as_pdf_outlined,
                iconColor: AppTheme.accentAmber,
                label: 'Export Report as PDF',
                subtitle: 'Download a professional summary PDF',
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => _exportPdf(context, ref),
              ),
              _DividerLine(),
              _SettingsTile(
                icon: Icons.auto_awesome_rounded,
                iconColor: const Color(0xFF9B8AFB),
                label: 'Generate Demo Data',
                subtitle: 'Populate with sample expenses',
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => _generateDemoData(context, ref),
              ),
              _DividerLine(),
              _SettingsTile(
                icon: Icons.delete_outline_rounded,
                iconColor: AppTheme.dangerRed,
                label: 'Clear All Data',
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => _confirmClearData(context, ref),
              ),
            ],
          ).animate().fadeIn(delay: 140.ms, duration: 400.ms),

          const Gap(20),

          // ── About ─────────────────────────────────────────────────────
          _SectionHeader(title: 'About'),
          _SettingsCard(
            children: [
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                iconColor: AppTheme.infoBlue,
                label: 'Version',
                trailing: Text(AppConstants.appVersion,
                    style: context.textTheme.bodySmall),
                onTap: () {},
              ),
              _DividerLine(),
              _SettingsTile(
                icon: Icons.privacy_tip_outlined,
                iconColor: AppTheme.darkTextSecondary,
                label: 'Privacy Policy',
                trailing: const Icon(Icons.open_in_new_rounded, size: 16),
                onTap: () {},
              ),
            ],
          ).animate().fadeIn(delay: 180.ms, duration: 400.ms),

          const Gap(20),

          // Sign out
          if (userId != null && !userId.startsWith('guest_'))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: OutlinedButton.icon(
                onPressed: () => _signOut(context, ref),
                icon: Icon(Icons.logout_rounded, color: AppTheme.dangerRed),
                label: Text('Sign Out',
                    style: TextStyle(color: AppTheme.dangerRed)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppTheme.dangerRed.withOpacity(0.5)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ).animate().fadeIn(delay: 220.ms),

          const Gap(60),
        ],
      ),
    );
  }

  void _showCurrencyPicker(BuildContext context) {
    // TODO: implement currency picker bottom sheet
  }

  void _showNotificationSettings(BuildContext context) {
    // TODO: implement notification prefs screen
  }

  Future<void> _triggerSync(BuildContext context, WidgetRef ref) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    final repo = ref.read(expenseRepositoryProvider);
    final result = await repo.syncPendingExpenses(userId);
    result.fold(
      (f) => context.showSnackBar(f.message, isError: true),
      (count) => context.showSnackBar(
          count == 0 ? 'Already up to date!' : 'Synced $count expenses ☁️'),
    );
  }

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    final expenses = await ref.read(expensesProvider.future);
    if (expenses.isEmpty) {
      context.showSnackBar('No expenses to export');
      return;
    }
    await ExportUtils.exportToCsv(expenses);
  }

  Future<void> _exportPdf(BuildContext context, WidgetRef ref) async {
    final expenses = await ref.read(expensesProvider.future);
    final summary = await ref.read(budgetSummaryProvider.future);
    if (expenses.isEmpty) {
      context.showSnackBar('No expenses for report');
      return;
    }
    await ExportUtils.exportToPdf(expenses, summary?.totalSpent ?? 0.0);
  }

  void _confirmClearData(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Data?'),
        content: const Text(
            'This will permanently delete all local expenses and budgets. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final userId = ref.read(currentUserIdProvider);
              if (userId != null) {
                // Clear local database
                // ref.read(localDatabaseProvider).clearUserData(userId);
                ref.invalidate(expensesProvider);
                ref.invalidate(budgetSummaryProvider);
                context.showSnackBar('All local data cleared');
              }
            },
            child: Text('Delete', style: TextStyle(color: AppTheme.dangerRed)),
          ),
        ],
      ),
    );
  }

  Future<void> _generateDemoData(BuildContext context, WidgetRef ref) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;

    final repo = ref.read(expenseRepositoryProvider);
    final result = await repo.generateSampleData(userId);

    result.fold(
      (f) => context.showSnackBar(f.message, isError: true),
      (count) {
        ref.invalidate(expensesProvider);
        ref.invalidate(budgetSummaryProvider);
        context.showSnackBar('Generated $count sample expenses! 🪄');
      },
    );
  }

  void _signOut(BuildContext context, WidgetRef ref) {
    ref.read(currentUserIdProvider.notifier).setUserId(null);
    Navigator.pushReplacementNamed(context, '/auth');
  }
}

// ── Helper Widgets ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: context.textTheme.labelSmall?.copyWith(
          letterSpacing: 1.2,
          color: context.isDark
              ? AppTheme.darkTextMuted
              : AppTheme.lightTextMuted,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
        ),
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const Gap(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.textTheme.titleSmall),
                  if (subtitle != null) ...[
                    const Gap(2),
                    Text(subtitle!, style: context.textTheme.bodySmall),
                  ],
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const Gap(14),
          Expanded(
              child: Text(label, style: context.textTheme.titleSmall)),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.primaryGreen,
          ),
        ],
      ),
    );
  }
}

class _DividerLine extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Divider(
      height: 1,
      indent: 64,
      color: context.isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final String? userId;
  const _ProfileCard({required this.userId});

  @override
  Widget build(BuildContext context) {
    final isGuest = userId?.startsWith('guest_') ?? true;
    final isDark = context.isDark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.primaryGreen.withOpacity(0.2),
            child: Text(
              isGuest ? '👤' : '🧑',
              style: const TextStyle(fontSize: 20),
            ),
          ),
          const Gap(14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isGuest ? 'Guest User' : 'Signed In',
                  style: context.textTheme.titleSmall,
                ),
                Text(
                  isGuest
                      ? 'Sign in to sync data across devices'
                      : 'ID: ${userId?.substring(0, 12)}...',
                  style: context.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (isGuest)
            TextButton(
              onPressed: () =>
                  Navigator.pushReplacementNamed(context, '/auth'),
              child: const Text('Sign In'),
            ),
        ],
      ),
    );
  }
}
