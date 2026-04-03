// lib/domain/repositories/budget_repository.dart
import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/budget.dart';

abstract class BudgetRepository {
  /// Get budget for a specific month/year.
  Future<Either<Failure, Budget?>> getBudget({
    required String userId,
    required int month,
    required int year,
  });

  /// Set or update the budget for a month.
  Future<Either<Failure, Budget>> setBudget(Budget budget);

  /// Get budget summary with spending stats.
  Future<Either<Failure, BudgetSummary>> getBudgetSummary({
    required String userId,
    required int month,
    required int year,
  });

  /// Get monthly spending trend for the past N months.
  Future<Either<Failure, List<MonthlyStat>>> getMonthlyTrend({
    required String userId,
    int months = 6,
  });
}
