// lib/presentation/screens/expenses/add_expense_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:uuid/uuid.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../core/utils/notification_service.dart';
import '../../../domain/entities/expense.dart';
import '../../providers/providers.dart';

class AddExpenseScreen extends ConsumerStatefulWidget {
  final Expense? existingExpense;
  const AddExpenseScreen({super.key, this.existingExpense});

  @override
  ConsumerState<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends ConsumerState<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _amountFocus = FocusNode();

  String _selectedCategory = 'food';
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  bool get isEditing => widget.existingExpense != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      final e = widget.existingExpense!;
      _amountCtrl.text = e.amount.toStringAsFixed(2);
      _selectedCategory = e.categoryId;
      _selectedDate = e.date;
      _noteCtrl.text = e.note ?? '';
    }
    // Auto-focus amount field after frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _amountFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Expense' : 'Add Expense'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (isEditing)
            IconButton(
              icon: Icon(Icons.delete_outline_rounded,
                  color: AppTheme.dangerRed),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ── Amount Input ──────────────────────────────────────────────
            _AmountField(
              controller: _amountCtrl,
              focusNode: _amountFocus,
            ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1, end: 0),

            const Gap(24),

            // ── Category Picker ───────────────────────────────────────────
            Text('Category', style: context.textTheme.titleSmall),
            const Gap(12),
            _CategoryGrid(
              selected: _selectedCategory,
              onSelected: (id) => setState(() => _selectedCategory = id),
            ).animate().fadeIn(delay: 80.ms, duration: 400.ms),

            const Gap(24),

            // ── Date Picker ───────────────────────────────────────────────
            Text('Date', style: context.textTheme.titleSmall),
            const Gap(8),
            _DatePickerRow(
              selected: _selectedDate,
              onChanged: (date) => setState(() => _selectedDate = date),
            ).animate().fadeIn(delay: 120.ms, duration: 400.ms),

            const Gap(24),

            // ── Note Input ────────────────────────────────────────────────
            Text('Note (optional)', style: context.textTheme.titleSmall),
            const Gap(8),
            TextFormField(
              controller: _noteCtrl,
              maxLines: 3,
              maxLength: 200,
              decoration: const InputDecoration(
                hintText: 'Add a note about this expense...',
                counterText: '',
              ),
            ).animate().fadeIn(delay: 160.ms, duration: 400.ms),

            const Gap(32),

            // ── Save Button ───────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveExpense,
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.black),
                      )
                    : Text(isEditing ? 'Update Expense' : 'Save Expense'),
              ),
            ).animate().fadeIn(delay: 200.ms, duration: 400.ms),

            const Gap(40),
          ],
        ),
      ),
    );
  }

  Future<void> _saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountCtrl.text.replaceAll(',', ''));
    if (amount == null || amount <= 0) {
      context.showSnackBar('Please enter a valid amount', isError: true);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final userId = ref.read(currentUserIdProvider) ?? 'anonymous';
      final repo = ref.read(expenseRepositoryProvider);
      final now = DateTime.now();

      final expense = Expense(
        id: isEditing ? widget.existingExpense!.id : const Uuid().v4(),
        userId: userId,
        amount: amount,
        categoryId: _selectedCategory,
        date: _selectedDate,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        isSynced: false,
        createdAt: isEditing ? widget.existingExpense!.createdAt : now,
        updatedAt: now,
      );

      final result = isEditing
          ? await repo.updateExpense(expense)
          : await repo.addExpense(expense);

      result.fold(
        (failure) {
          context.showSnackBar(failure.message, isError: true);
        },
        (_) async {
          // Invalidate providers to refresh UI
          ref.invalidate(expensesProvider);
          ref.invalidate(budgetSummaryProvider);

          // Check if budget alert should fire
          final summary = await ref.read(budgetSummaryProvider.future);
          if (summary != null && summary.budgetAmount > 0) {
            await NotificationService().checkAndNotifyBudget(
              spent: summary.totalSpent,
              budget: summary.budgetAmount,
              currency: AppConstants.defaultCurrency,
            );
          }

          if (mounted) {
            context.showSnackBar(
                isEditing ? 'Expense updated!' : 'Expense saved!');
            Navigator.pop(context);
          }
        },
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Expense?'),
        content: const Text(
            'This action cannot be undone. The expense will be permanently deleted.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final repo = ref.read(expenseRepositoryProvider);
              await repo.deleteExpense(widget.existingExpense!.id);
              ref.invalidate(expensesProvider);
              ref.invalidate(budgetSummaryProvider);
              if (mounted) Navigator.pop(context);
            },
            child: Text('Delete',
                style: TextStyle(color: AppTheme.dangerRed)),
          ),
        ],
      ),
    );
  }
}

// ── Amount Field ──────────────────────────────────────────────────────────────

class _AmountField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;

  const _AmountField({required this.controller, required this.focusNode});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Amount',
              style: context.textTheme.titleSmall?.copyWith(
                color: isDark
                    ? AppTheme.darkTextSecondary
                    : AppTheme.lightTextSecondary,
              )),
          const Gap(8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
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
                  controller: controller,
                  focusNode: focusNode,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  style: context.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: const InputDecoration(
                    hintText: '0.00',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter an amount';
                    final d = double.tryParse(v);
                    if (d == null || d <= 0) return 'Enter a valid amount';
                    return null;
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Category Grid ─────────────────────────────────────────────────────────────

class _CategoryGrid extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelected;

  const _CategoryGrid({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.9,
      children: ExpenseCategories.all.map((cat) {
        final isSelected = cat.id == selected;
        final color = hexToColor(cat.colorHex);
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelected(cat.id);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected
                  ? color.withOpacity(0.2)
                  : (context.isDark ? AppTheme.darkCard : AppTheme.lightCard),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? color : (context.isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(cat.icon, style: const TextStyle(fontSize: 22)),
                const Gap(4),
                Text(
                  cat.label.split(' ').first,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: isSelected ? color : null,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Date Picker Row ───────────────────────────────────────────────────────────

class _DatePickerRow extends StatelessWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;

  const _DatePickerRow({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final quickDates = [
      ('Today', DateTime.now()),
      ('Yesterday', DateTime.now().subtract(const Duration(days: 1))),
    ];

    return Row(
      children: [
        // Quick date chips
        ...quickDates.map((q) {
          final isSelected = _isSameDay(selected, q.$2);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(q.$2),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primaryGreen.withOpacity(0.15)
                      : (isDark ? AppTheme.darkCard : AppTheme.lightCard),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primaryGreen
                        : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
                  ),
                ),
                child: Text(
                  q.$1,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: isSelected ? AppTheme.primaryGreen : null,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }),
        // Custom date picker
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: selected,
              firstDate: DateTime(2020),
              lastDate: DateTime.now(),
            );
            if (picked != null) onChanged(picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.calendar_today_rounded, size: 14),
                const Gap(6),
                Text(
                  formatDateShort(selected),
                  style: context.textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
