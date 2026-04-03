// lib/presentation/screens/expenses/expenses_list_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../providers/providers.dart';
import '../../widgets/common/app_shimmer.dart';
import '../../widgets/expense_card/expense_list_tile.dart';
import 'add_expense_screen.dart';

class ExpensesListScreen extends ConsumerStatefulWidget {
  const ExpensesListScreen({super.key});

  @override
  ConsumerState<ExpensesListScreen> createState() => _ExpensesListScreenState();
}

class _ExpensesListScreenState extends ConsumerState<ExpensesListScreen> {
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final expensesAsync = ref.watch(filteredExpensesProvider);
    final selectedCategory = ref.watch(selectedCategoryFilterProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expenses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search Bar ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search expenses...',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ).animate().fadeIn(duration: 300.ms),

          // ── Category Filter Chips ─────────────────────────────────────
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _FilterChip(
                  label: 'All',
                  isSelected: selectedCategory == null,
                  onTap: () => ref
                      .read(selectedCategoryFilterProvider.notifier)
                      .state = null,
                ),
                ...ExpenseCategories.all.map((cat) => _FilterChip(
                      label: '${cat.icon} ${cat.label.split(' ').first}',
                      isSelected: selectedCategory == cat.id,
                      color: hexToColor(cat.colorHex),
                      onTap: () => ref
                          .read(selectedCategoryFilterProvider.notifier)
                          .state = cat.id,
                    )),
              ],
            ),
          ).animate().fadeIn(delay: 60.ms, duration: 300.ms),

          const Gap(8),
          const Divider(height: 1),

          // ── Expense List ──────────────────────────────────────────────
          Expanded(
            child: expensesAsync.when(
              loading: () => ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: 6,
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppShimmer(height: 72, borderRadius: 12),
                ),
              ),
              error: (e, _) => Center(
                child: Text('Error: $e',
                    style: context.textTheme.bodyMedium),
              ),
              data: (expenses) {
                // Apply search filter
                final filtered = _searchQuery.isEmpty
                    ? expenses
                    : expenses.where((e) {
                        final cat = ExpenseCategories.fromId(e.categoryId);
                        return cat.label
                                .toLowerCase()
                                .contains(_searchQuery) ||
                            (e.note?.toLowerCase().contains(_searchQuery) ??
                                false) ||
                            e.amount.toString().contains(_searchQuery);
                      }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('🔍',
                            style: const TextStyle(fontSize: 48)),
                        const Gap(12),
                        Text(
                          _searchQuery.isNotEmpty
                              ? 'No expenses match "$_searchQuery"'
                              : 'No expenses this month',
                          style: context.textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                // Group by date
                final grouped = <String, List<dynamic>>{};
                for (final expense in filtered) {
                  final key = formatDateRelative(expense.date);
                  grouped.putIfAbsent(key, () => []).add(expense);
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                  itemCount: grouped.length,
                  itemBuilder: (_, groupIdx) {
                    final dateKey = grouped.keys.elementAt(groupIdx);
                    final dayExpenses = grouped[dateKey]!;
                    final dayTotal = dayExpenses.fold<double>(
                        0, (sum, e) => sum + (e.amount as double));

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Date header
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(dateKey,
                                  style: context.textTheme.labelMedium
                                      ?.copyWith(
                                    color: isDark
                                        ? AppTheme.darkTextSecondary
                                        : AppTheme.lightTextSecondary,
                                    fontWeight: FontWeight.w600,
                                  )),
                              Text(
                                formatCurrency(dayTotal),
                                style: context.textTheme.labelMedium
                                    ?.copyWith(
                                  color: AppTheme.dangerRed,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Expense items
                        ...dayExpenses.asMap().entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ExpenseListTile(
                              expense: entry.value,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => AddExpenseScreen(
                                      existingExpense: entry.value),
                                ),
                              ).then((_) {
                                ref.invalidate(expensesProvider);
                                ref.invalidate(budgetSummaryProvider);
                              }),
                              onDelete: () async {
                                final repo =
                                    ref.read(expenseRepositoryProvider);
                                await repo.deleteExpense(entry.value.id);
                                ref.invalidate(expensesProvider);
                                ref.invalidate(budgetSummaryProvider);
                              },
                            ).animate().fadeIn(
                                delay: (entry.key * 40).ms,
                                duration: 300.ms),
                          );
                        }),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final activeColor = color ?? AppTheme.primaryGreen;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withOpacity(0.15)
              : (isDark ? AppTheme.darkCard : AppTheme.lightCard),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? activeColor
                : (isDark ? AppTheme.darkBorder : AppTheme.lightBorder),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: context.textTheme.labelSmall?.copyWith(
            color: isSelected ? activeColor : null,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
