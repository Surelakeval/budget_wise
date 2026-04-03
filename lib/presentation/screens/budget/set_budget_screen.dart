// lib/presentation/screens/budget/set_budget_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../domain/entities/budget.dart';
import '../../providers/providers.dart';

class SetBudgetScreen extends ConsumerStatefulWidget {
  const SetBudgetScreen({super.key});

  @override
  ConsumerState<SetBudgetScreen> createState() => _SetBudgetScreenState();
}

class _SetBudgetScreenState extends ConsumerState<SetBudgetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  bool _isSaving = false;

  // Preset budget amounts for quick selection
  static const _presets = [5000.0, 10000.0, 15000.0, 20000.0, 30000.0, 50000.0];

  @override
  void initState() {
    super.initState();
    _loadExistingBudget();
  }

  Future<void> _loadExistingBudget() async {
    final userId = ref.read(currentUserIdProvider) ?? 'anonymous';
    final now = DateTime.now();
    final repo = ref.read(budgetRepositoryProvider);
    final result = await repo.getBudget(
        userId: userId, month: now.month, year: now.year);
    result.fold((_) {}, (budget) {
      if (budget != null && mounted) {
        _amountCtrl.text = budget.amount.toStringAsFixed(0);
      }
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isDark = context.isDark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Budget'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? [const Color(0xFF1A2332), AppTheme.darkCard]
                      : [const Color(0xFFE8F5E9), AppTheme.lightCard],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.primaryGreen.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.tune_rounded,
                        color: AppTheme.primaryGreen, size: 24),
                  ),
                  const Gap(16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Set Budget for',
                            style: context.textTheme.bodySmall?.copyWith(
                              color: isDark
                                  ? AppTheme.darkTextSecondary
                                  : AppTheme.lightTextSecondary,
                            )),
                        Text(formatMonth(now),
                            style: context.textTheme.titleLarge?.copyWith(
                              color: AppTheme.primaryGreen,
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(duration: 400.ms),

            const Gap(28),

            // Amount label
            Text('Budget Amount', style: context.textTheme.titleSmall),
            const Gap(10),

            // Amount input
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    AppConstants.defaultCurrency,
                    style: context.textTheme.displaySmall?.copyWith(
                      color: AppTheme.primaryGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Gap(8),
                  Expanded(
                    child: TextFormField(
                      controller: _amountCtrl,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      style: context.textTheme.displaySmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                      decoration: const InputDecoration(
                        hintText: '0',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Enter a budget amount';
                        final d = double.tryParse(v);
                        if (d == null || d <= 0) return 'Enter a valid amount';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(delay: 80.ms, duration: 400.ms),

            const Gap(20),

            // Quick presets
            Text('Quick Presets', style: context.textTheme.titleSmall),
            const Gap(10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((preset) {
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _amountCtrl.text = preset.toStringAsFixed(0);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark
                            ? AppTheme.darkBorder
                            : AppTheme.lightBorder,
                      ),
                    ),
                    child: Text(
                      formatCurrencyCompact(preset),
                      style: context.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ).animate().fadeIn(delay: 140.ms, duration: 400.ms),

            const Gap(24),

            // Alerts info card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.accentAmber.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppTheme.accentAmber.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications_active_rounded,
                          color: AppTheme.accentAmber, size: 16),
                      const Gap(8),
                      Text('Smart Alerts',
                          style: context.textTheme.labelMedium?.copyWith(
                            color: AppTheme.accentAmber,
                            fontWeight: FontWeight.w600,
                          )),
                    ],
                  ),
                  const Gap(8),
                  _alertRow(context, '⚠️',
                      'Warning at 80% — You\'ll be notified when spending hits 80% of budget'),
                  const Gap(6),
                  _alertRow(context, '🚨',
                      'Critical at 100% — Alert fires the moment budget is exceeded'),
                ],
              ),
            ).animate().fadeIn(delay: 180.ms, duration: 400.ms),

            const Gap(32),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveBudget,
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.black),
                      )
                    : const Text('Save Budget'),
              ),
            ).animate().fadeIn(delay: 220.ms, duration: 400.ms),

            const Gap(40),
          ],
        ),
      ),
    );
  }

  Widget _alertRow(BuildContext context, String emoji, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(emoji),
        const Gap(8),
        Expanded(
          child: Text(text,
              style: context.textTheme.bodySmall?.copyWith(
                color: context.isDark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
              )),
        ),
      ],
    );
  }

  Future<void> _saveBudget() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountCtrl.text);
    setState(() => _isSaving = true);

    try {
      final userId = ref.read(currentUserIdProvider) ?? 'anonymous';
      final now = DateTime.now();
      final repo = ref.read(budgetRepositoryProvider);

      // Try to get existing budget ID for update
      final existingResult = await repo.getBudget(
          userId: userId, month: now.month, year: now.year);
      final existingId = existingResult.fold((_) => null, (b) => b?.id);

      final budget = Budget(
        id: existingId ?? const Uuid().v4(),
        userId: userId,
        amount: amount,
        month: now.month,
        year: now.year,
        createdAt: now,
      );

      final result = await repo.setBudget(budget);
      result.fold(
        (failure) => context.showSnackBar(failure.message, isError: true),
        (_) {
          ref.invalidate(budgetSummaryProvider);
          context.showSnackBar('Budget saved! 🎯');
          Navigator.pop(context);
        },
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
