// lib/presentation/screens/analytics/analytics_screen.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/app_utils.dart';
import '../../../domain/entities/budget.dart';
import '../../providers/providers.dart';
import '../../widgets/common/app_shimmer.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(budgetSummaryProvider);
    final trendAsync = ref.watch(monthlyTrendProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Category Pie Chart ────────────────────────────────────────
          summaryAsync.when(
            loading: () => AppShimmer(height: 340, borderRadius: 16),
            error: (_, __) => const SizedBox.shrink(),
            data: (summary) {
              if (summary == null || summary.categoryBreakdown.isEmpty) {
                return _EmptyState(
                  icon: '📊',
                  message: 'No data for this month yet',
                );
              }
              return _CategoryPieSection(summary: summary)
                  .animate()
                  .fadeIn(duration: 500.ms);
            },
          ),

          const Gap(20),

          // ── Monthly Bar Chart ─────────────────────────────────────────
          trendAsync.when(
            loading: () => AppShimmer(height: 280, borderRadius: 16),
            error: (_, __) => const SizedBox.shrink(),
            data: (stats) {
              if (stats.isEmpty) return const SizedBox.shrink();
              return _MonthlyBarSection(stats: stats)
                  .animate()
                  .fadeIn(delay: 200.ms, duration: 500.ms);
            },
          ),

          const Gap(20),

          // ── Smart Savings Suggestions ─────────────────────────────────
          summaryAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (summary) {
              if (summary == null) return const SizedBox.shrink();
              return _SavingsSuggestions(summary: summary)
                  .animate()
                  .fadeIn(delay: 350.ms, duration: 500.ms);
            },
          ),

          const Gap(80),
        ],
      ),
    );
  }
}

// ── Category Pie Section ──────────────────────────────────────────────────────

class _CategoryPieSection extends StatefulWidget {
  final dynamic summary;
  const _CategoryPieSection({required this.summary});

  @override
  State<_CategoryPieSection> createState() => _CategoryPieSectionState();
}

class _CategoryPieSectionState extends State<_CategoryPieSection> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final breakdown = widget.summary.categoryBreakdown as Map<String, double>;
    final total = widget.summary.totalSpent as double;
    final isDark = context.isDark;

    // Build sorted entries (largest first)
    final entries = breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final sections = entries.asMap().entries.map((e) {
      final idx = e.key;
      final entry = e.value;
      final cat = ExpenseCategories.fromId(entry.key);
      final color = hexToColor(cat.colorHex);
      final isTouched = idx == _touchedIndex;
      final pct = total > 0 ? entry.value / total : 0.0;

      return PieChartSectionData(
        value: entry.value,
        color: color,
        radius: isTouched ? 70 : 60,
        title: isTouched ? '${(pct * 100).toStringAsFixed(1)}%' : '',
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        badgeWidget: isTouched
            ? Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Text(cat.icon,
                    style: const TextStyle(fontSize: 12)),
              )
            : null,
        badgePositionPercentageOffset: 1.1,
      );
    }).toList();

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
          Text('Spending by Category',
              style: context.textTheme.titleMedium),
          Text('Total: ${formatCurrency(total)}',
              style: context.textTheme.bodySmall?.copyWith(
                color: AppTheme.primaryGreen,
              )),
          const Gap(20),
          SizedBox(
            height: 200,
            child: PieChart(
              PieChartData(
                pieTouchData: PieTouchData(
                  touchCallback: (event, response) {
                    if (event.isInterestedForInteractions &&
                        response?.touchedSection != null) {
                      setState(() {
                        _touchedIndex =
                            response!.touchedSection!.touchedSectionIndex;
                      });
                    } else {
                      setState(() => _touchedIndex = -1);
                    }
                  },
                ),
                sections: sections,
                centerSpaceRadius: 55,
                sectionsSpace: 2,
              ),
            ),
          ),
          const Gap(16),
          // Legend
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: entries.map((entry) {
              final cat = ExpenseCategories.fromId(entry.key);
              final color = hexToColor(cat.colorHex);
              final pct = total > 0 ? (entry.value / total * 100) : 0.0;
              return _LegendItem(
                icon: cat.icon,
                label: cat.label.split(' ').first,
                value: formatCurrency(entry.value),
                pct: '${pct.toStringAsFixed(1)}%',
                color: color,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String icon;
  final String label;
  final String value;
  final String pct;
  final Color color;

  const _LegendItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.pct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const Gap(6),
        Text('$icon $label',
            style: context.textTheme.labelSmall),
        const Gap(4),
        Text(value,
            style: context.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
            )),
        const Gap(4),
        Text('($pct)',
            style: context.textTheme.labelSmall?.copyWith(
              color: color,
            )),
      ],
    );
  }
}

// ── Monthly Bar Chart Section ─────────────────────────────────────────────────

class _MonthlyBarSection extends StatelessWidget {
  final List<MonthlyStat> stats;
  const _MonthlyBarSection({required this.stats});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final maxY = stats.isEmpty
        ? 1000.0
        : stats.map((s) => s.totalSpent).reduce((a, b) => a > b ? a : b) * 1.2;

    final barGroups = stats.asMap().entries.map((e) {
      final idx = e.key;
      final stat = e.value;
      return BarChartGroupData(
        x: idx,
        barRods: [
          BarChartRodData(
            toY: stat.totalSpent,
            color: AppTheme.primaryGreen,
            width: 20,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(6),
            ),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: maxY,
              color: isDark
                  ? AppTheme.darkBorder
                  : Colors.grey.shade100,
            ),
          ),
        ],
      );
    }).toList();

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
          Text('Monthly Trend', style: context.textTheme.titleMedium),
          Text('Last ${stats.length} months',
              style: context.textTheme.bodySmall),
          const Gap(20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                barGroups: barGroups,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (v) => FlLine(
                    color: isDark
                        ? AppTheme.darkBorder
                        : Colors.grey.shade200,
                    strokeWidth: 1,
                    dashArray: [4, 4],
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 52,
                      getTitlesWidget: (value, meta) => Text(
                        formatCurrencyCompact(value),
                        style: context.textTheme.labelSmall,
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= stats.length) {
                          return const SizedBox.shrink();
                        }
                        final stat = stats[idx];
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            DateFormat('MMM').format(
                                DateTime(stat.year, stat.month)),
                            style: context.textTheme.labelSmall,
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) =>
                        isDark ? AppTheme.darkSurface : Colors.white,
                    tooltipBorder: BorderSide(
                      color: isDark
                          ? AppTheme.darkBorder
                          : AppTheme.lightBorder,
                    ),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final stat = stats[group.x];
                      return BarTooltipItem(
                        '${DateFormat('MMM yy').format(DateTime(stat.year, stat.month))}\n',
                        context.textTheme.labelSmall!,
                        children: [
                          TextSpan(
                            text: formatCurrency(rod.toY),
                            style: context.textTheme.labelMedium?.copyWith(
                              color: AppTheme.primaryGreen,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Smart Savings Suggestions ─────────────────────────────────────────────────

class _SavingsSuggestions extends StatelessWidget {
  final dynamic summary;
  const _SavingsSuggestions({required this.summary});

  List<_Suggestion> _generateSuggestions(dynamic summary) {
    final suggestions = <_Suggestion>[];
    final breakdown = summary.categoryBreakdown as Map<String, double>;
    final total = summary.totalSpent as double;
    final budget = summary.budgetAmount as double;

    if (total == 0) return suggestions;

    // Find top spending category
    if (breakdown.isNotEmpty) {
      final topEntry = breakdown.entries
          .reduce((a, b) => a.value > b.value ? a : b);
      final cat = ExpenseCategories.fromId(topEntry.key);
      final pct = topEntry.value / total * 100;

      if (pct > 40) {
        suggestions.add(_Suggestion(
          icon: '💡',
          title: '${cat.label} is your biggest expense',
          body:
              'You\'re spending ${pct.toStringAsFixed(0)}% of your budget on ${cat.label.toLowerCase()}. '
              'Consider setting a sub-limit for this category.',
          color: AppTheme.warningOrange,
        ));
      }
    }

    // Budget exceeded
    if (budget > 0 && total > budget) {
      final overspent = total - budget;
      suggestions.add(_Suggestion(
        icon: '🎯',
        title: 'Reduce spending by ${formatCurrency(overspent)}',
        body:
            'You\'ve exceeded your monthly budget. Try cutting back on discretionary categories like food & entertainment.',
        color: AppTheme.dangerRed,
      ));
    }

    // Low spending — good job message
    if (budget > 0 && total < budget * 0.5) {
      suggestions.add(_Suggestion(
        icon: '🏆',
        title: 'You\'re on track!',
        body:
            'You\'ve only used ${(total / budget * 100).toStringAsFixed(0)}% of your budget. '
            'Consider investing the surplus!',
        color: AppTheme.primaryGreen,
      ));
    }

    // Generic tip
    suggestions.add(const _Suggestion(
      icon: '📅',
      title: 'Log expenses daily',
      body:
          'Users who log expenses every day are 3× more likely to stay within budget.',
      color: AppTheme.infoBlue,
    ));

    return suggestions;
  }

  @override
  Widget build(BuildContext context) {
    final suggestions = _generateSuggestions(summary);
    if (suggestions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Smart Suggestions', style: context.textTheme.titleMedium),
        const Gap(12),
        ...suggestions.map((s) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SuggestionCard(suggestion: s),
            )),
      ],
    );
  }
}

class _Suggestion {
  final String icon;
  final String title;
  final String body;
  final Color color;

  const _Suggestion({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });
}

class _SuggestionCard extends StatelessWidget {
  final _Suggestion suggestion;
  const _SuggestionCard({required this.suggestion});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: suggestion.color.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: suggestion.color.withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(suggestion.icon, style: const TextStyle(fontSize: 20)),
          const Gap(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(suggestion.title,
                    style: context.textTheme.titleSmall?.copyWith(
                      color: suggestion.color,
                    )),
                const Gap(4),
                Text(suggestion.body,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? AppTheme.darkTextSecondary
                          : AppTheme.lightTextSecondary,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String icon;
  final String message;
  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(40),
      alignment: Alignment.center,
      child: Column(
        children: [
          Image.asset(
            'assets/images/empty_state.png',
            height: 140,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                Text(icon, style: const TextStyle(fontSize: 48)),
          ),
          const Gap(12),
          Text(message,
              style: context.textTheme.bodyMedium,
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
