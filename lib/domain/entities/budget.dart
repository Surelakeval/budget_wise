// lib/domain/entities/budget.dart
import 'package:equatable/equatable.dart';

/// Monthly budget entity.
class Budget extends Equatable {
  final String id;
  final String userId;
  final double amount;
  final int month; // 1–12
  final int year;
  final bool isSynced;
  final DateTime createdAt;

  const Budget({
    required this.id,
    required this.userId,
    required this.amount,
    required this.month,
    required this.year,
    this.isSynced = false,
    required this.createdAt,
  });

  Budget copyWith({
    String? id,
    String? userId,
    double? amount,
    int? month,
    int? year,
    bool? isSynced,
    DateTime? createdAt,
  }) {
    return Budget(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      month: month ?? this.month,
      year: year ?? this.year,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [id, userId, amount, month, year];
}

/// Result of budget calculation for a given month
class BudgetSummary {
  final Budget? budget;
  final double totalSpent;
  final double budgetAmount;
  final Map<String, double> categoryBreakdown;
  final List<MonthlyStat> monthlyTrend;

  const BudgetSummary({
    required this.budget,
    required this.totalSpent,
    required this.budgetAmount,
    required this.categoryBreakdown,
    required this.monthlyTrend,
  });

  double get usagePercent =>
      budgetAmount > 0 ? (totalSpent / budgetAmount).clamp(0, double.infinity) : 0;

  double get remaining => (budgetAmount - totalSpent).clamp(0, double.infinity);

  bool get isWarning => usagePercent >= 0.80 && usagePercent < 1.0;
  bool get isExceeded => usagePercent >= 1.0;
}

class MonthlyStat {
  final int month;
  final int year;
  final double totalSpent;
  final double budget;

  const MonthlyStat({
    required this.month,
    required this.year,
    required this.totalSpent,
    required this.budget,
  });
}
