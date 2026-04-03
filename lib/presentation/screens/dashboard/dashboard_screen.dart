// lib/presentation/screens/dashboard/dashboard_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../providers/providers.dart';
import '../../widgets/charts/budget_ring_chart.dart';
import '../../widgets/charts/category_pie_chart.dart';
import '../../widgets/common/app_shimmer.dart';
import '../../widgets/expense_card/expense_list_tile.dart';
import '../expenses/add_expense_screen.dart';
import '../budget/set_budget_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(budgetSummaryProvider);
    final expensesAsync = ref.watch(expensesProvider);
    final selectedMonth = ref.watch(selectedMonthProvider);
    final isDark = context.isDark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── App Bar ──────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 0,
            floating: true,
            pinned: false,
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            title: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded,
                      color: Colors.black, size: 18),
                ),
                const Gap(10),
                Text(AppConstants.appName,
                    style: context.textTheme.headlineSmall),
              ],
            ),
            actions: [
              // Month picker
              GestureDetector(
                onTap: () => _showMonthPicker(context, ref, selectedMonth),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.calendar_month_rounded, size: 14),
                      const Gap(4),
                      Text(
                        DateFormat('MMM yyyy').format(selectedMonth),
                        style: context.textTheme.labelMedium,
                      ),
                      const Gap(2),
                      const Icon(Icons.expand_more_rounded, size: 14),
                    ],
                  ),
                ),
              ),
              const Gap(8),
              // Notification bell
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () {},
              ),
              const Gap(4),
            ],
          ),

          // ── Content ───────────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const Gap(8),

                // Budget Overview Card
                summaryAsync.when(
                  loading: () => const AppShimmer(height: 200, borderRadius: 20),
                  error: (_, __) => const _ErrorCard(message: 'Failed to load budget'),
                  data: (summary) => _BudgetOverviewCard(summary: summary)
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .slideY(begin: 0.1, end: 0),
                ),

                const Gap(20),

                // Quick Actions Row
                _QuickActionsRow(
                  onAddExpense: () => _navigateToAddExpense(context),
                  onSetBudget: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SetBudgetScreen()),
                  ),
                ).animate().fadeIn(delay: 100.ms, duration: 400.ms),

                const Gap(20),

                // Category Breakdown
                summaryAsync.when(
                  loading: () => const AppShimmer(height: 260, borderRadius: 16),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (summary) {
                    if (summary == null || summary.categoryBreakdown.isEmpty) {
                      return const _EmptyAnalytics();
                    }
                    return _CategorySection(summary: summary)
                        .animate()
                        .fadeIn(delay: 200.ms, duration: 400.ms);
                  },
                ),

                const Gap(20),

                // Recent Expenses Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Recent Expenses', style: context.textTheme.titleLarge),
                    TextButton(
                      onPressed: () {},
                      child: const Text('See All'),
                    ),
                  ],
                ),

                const Gap(8),

                // Expense List
                expensesAsync.when(
                  loading: () => Column(
                    children: List.generate(
                      3,
                      (_) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppShimmer(height: 72, borderRadius: 12),
                      ),
                    ),
                  ),
                  error: (_, __) => const _ErrorCard(message: 'Failed to load expenses'),
                  data: (expenses) {
                    if (expenses.isEmpty) {
                      return const _EmptyExpenses();
                    }
                    final recent = expenses.take(5).toList();
                    return Column(
                      children: recent
                          .asMap()
                          .entries
                          .map((entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ExpenseListTile(
                                  expense: entry.value,
                                  onTap: () => _navigateToEditExpense(
                                      context, entry.value),
                                  onDelete: () =>
                                      _deleteExpense(context, ref, entry.value.id),
                                ),
                              )
                                  .animate()
                                  .fadeIn(delay: (entry.key * 60).ms, duration: 350.ms)
                                  .slideX(begin: 0.05, end: 0))
                          .toList(),
                    );
                  },
                ),

                const Gap(100), // Bottom nav clearance
              ]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _navigateToAddExpense(context),
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add_rounded),
        label: Text('Add Expense',
            style: context.textTheme.labelLarge?.copyWith(color: Colors.black)),
      ).animate().scale(delay: 300.ms, duration: 400.ms, curve: Curves.elasticOut),
    );
  }

  void _navigateToAddExpense(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
    );
  }

  void _navigateToEditExpense(BuildContext context, dynamic expense) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddExpenseScreen(existingExpense: expense)),
    );
  }

  void _deleteExpense(BuildContext context, WidgetRef ref, String id) async {
    final repo = ref.read(expenseRepositoryProvider);
    await repo.deleteExpense(id);
    ref.invalidate(expensesProvider);
    ref.invalidate(budgetSummaryProvider);
    if (context.mounted) {
      context.showSnackBar('Expense deleted');
    }
  }

  Future<void> _showMonthPicker(
      BuildContext context, WidgetRef ref, DateTime current) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked != null) {
      ref.read(selectedMonthProvider.notifier).state =
          DateTime(picked.year, picked.month);
    }
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _BudgetOverviewCard extends StatelessWidget {
  final dynamic summary; // BudgetSummary?

  const _BudgetOverviewCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;

    if (summary == null) {
      return _NoBudgetCard();
    }

    final spent = summary.totalSpent as double;
    final budget = summary.budgetAmount as double;
    final usagePct = summary.usagePercent as double;
    final statusColor = budgetStatusColor(usagePct);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [const Color(0xFF1A2332), const Color(0xFF0D1117)]
              : [const Color(0xFFE8F5E9), const Color(0xFFF1F8E9)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: statusColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Total Spent',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                      )),
                  const Gap(4),
                  Text(
                    formatCurrency(spent),
                    style: context.textTheme.displaySmall?.copyWith(
                      color: statusColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              BudgetRingChart(
                spent: spent,
                budget: budget,
                size: 80,
              ),
            ],
          ),
          const Gap(16),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: usagePct.clamp(0.0, 1.0),
              backgroundColor: isDark
                  ? AppTheme.darkBorder
                  : Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              minHeight: 8,
            ),
          ),
          const Gap(10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                budgetStatusMessage(spent, budget),
                style: context.textTheme.bodySmall?.copyWith(color: statusColor),
              ),
              Text(
                'of ${formatCurrency(budget)}',
                style: context.textTheme.bodySmall?.copyWith(
                  color: isDark ? AppTheme.darkTextSecondary : AppTheme.lightTextSecondary,
                ),
              ),
            ],
          ),
          if (summary.isWarning || summary.isExceeded) ...[
            const Gap(12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: statusColor.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    summary.isExceeded
                        ? Icons.warning_amber_rounded
                        : Icons.info_outline_rounded,
                    color: statusColor,
                    size: 16,
                  ),
                  const Gap(8),
                  Expanded(
                    child: Text(
                      summary.isExceeded
                          ? 'You\'ve exceeded your monthly budget!'
                          : 'Approaching budget limit — be careful!',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NoBudgetCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: context.isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.savings_rounded,
                color: AppTheme.primaryGreen, size: 28),
          ),
          const Gap(16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No Budget Set', style: context.textTheme.titleMedium),
                const Gap(4),
                Text('Set a monthly budget to start tracking your spending',
                    style: context.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  final VoidCallback onAddExpense;
  final VoidCallback onSetBudget;

  const _QuickActionsRow({required this.onAddExpense, required this.onSetBudget});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ActionButton(
            icon: Icons.add_circle_outline_rounded,
            label: 'Add Expense',
            color: AppTheme.primaryGreen,
            onTap: onAddExpense,
          ),
        ),
        const Gap(12),
        Expanded(
          child: _ActionButton(
            icon: Icons.tune_rounded,
            label: 'Set Budget',
            color: AppTheme.accentAmber,
            onTap: onSetBudget,
          ),
        ),
        const Gap(12),
        Expanded(
          child: _ActionButton(
            icon: Icons.bar_chart_rounded,
            label: 'Analytics',
            color: AppTheme.infoBlue,
            onTap: () {},
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : AppTheme.lightCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const Gap(6),
            Text(label,
                style: context.textTheme.labelSmall,
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  final dynamic summary;

  const _CategorySection({required this.summary});

  @override
  Widget build(BuildContext context) {
    final breakdown = summary.categoryBreakdown as Map<String, double>;
    final total = summary.totalSpent as double;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Spending by Category', style: context.textTheme.titleMedium),
          const Gap(16),
          CategoryPieChart(breakdown: breakdown, totalSpent: total),
        ],
      ),
    );
  }
}

class _EmptyExpenses extends StatelessWidget {
  const _EmptyExpenses();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: context.isDark ? AppTheme.darkCard : AppTheme.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.isDark ? AppTheme.darkBorder : AppTheme.lightBorder,
        ),
      ),
      child: Column(
        children: [
          Image.asset(
            'assets/images/empty_state.png',
            height: 120,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                const Text('💸', style: TextStyle(fontSize: 40)),
          ),
          const Gap(12),
          Text('No expenses yet', style: context.textTheme.titleSmall),
          const Gap(4),
          Text('Tap the + button to add your first expense',
              style: context.textTheme.bodySmall,
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _EmptyAnalytics extends StatelessWidget {
  const _EmptyAnalytics();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.dangerRed.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.dangerRed.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.dangerRed, size: 20),
          const Gap(8),
          Text(message, style: context.textTheme.bodySmall),
        ],
      ),
    );
  }
}
