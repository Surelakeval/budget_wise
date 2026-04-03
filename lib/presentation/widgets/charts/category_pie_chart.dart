// lib/presentation/widgets/charts/category_pie_chart.dart
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/app_utils.dart';

class CategoryPieChart extends StatefulWidget {
  final Map<String, double> breakdown;
  final double totalSpent;

  const CategoryPieChart({
    super.key,
    required this.breakdown,
    required this.totalSpent,
  });

  @override
  State<CategoryPieChart> createState() => _CategoryPieChartState();
}

class _CategoryPieChartState extends State<CategoryPieChart> {
  int _touched = -1;

  @override
  Widget build(BuildContext context) {
    final entries = widget.breakdown.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final sections = entries.asMap().entries.map((e) {
      final idx = e.key;
      final entry = e.value;
      final cat = ExpenseCategories.fromId(entry.key);
      final color = hexToColor(cat.colorHex);
      final isTouched = idx == _touched;

      return PieChartSectionData(
        value: entry.value,
        color: color,
        radius: isTouched ? 55 : 46,
        title: '',
        showTitle: false,
      );
    }).toList();

    return Row(
      children: [
        SizedBox(
          width: 120,
          height: 120,
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (_, response) {
                  setState(() {
                    _touched = response?.touchedSection
                            ?.touchedSectionIndex ??
                        -1;
                  });
                },
              ),
              sections: sections,
              centerSpaceRadius: 28,
              sectionsSpace: 2,
            ),
          ),
        ),
        const Gap(16),
        Expanded(
          child: Column(
            children: entries.take(5).map((entry) {
              final cat = ExpenseCategories.fromId(entry.key);
              final color = hexToColor(cat.colorHex);
              final pct = widget.totalSpent > 0
                  ? entry.value / widget.totalSpent * 100
                  : 0.0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Text(cat.icon, style: const TextStyle(fontSize: 14)),
                    const Gap(8),
                    Expanded(
                      child: Text(
                        cat.label.split(' ').first,
                        style: Theme.of(context).textTheme.labelSmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${pct.toStringAsFixed(0)}%',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
