// lib/domain/repositories/expense_repository.dart
import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/expense.dart';

/// Contract that both local and remote data sources must satisfy.
abstract class ExpenseRepository {
  /// Get all expenses for the current user in a date range.
  Future<Either<Failure, List<Expense>>> getExpenses({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
  });

  /// Add a new expense (saves locally first, then syncs).
  Future<Either<Failure, Expense>> addExpense(Expense expense);

  /// Update an existing expense.
  Future<Either<Failure, Expense>> updateExpense(Expense expense);

  /// Delete an expense by ID.
  Future<Either<Failure, Unit>> deleteExpense(String id);

  /// Sync unsynced local expenses to Firebase.
  Future<Either<Failure, int>> syncPendingExpenses(String userId);

  /// Stream of expenses for real-time UI updates.
  Stream<List<Expense>> watchExpenses({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  });

  /// Generate sample data for demonstration.
  Future<Either<Failure, int>> generateSampleData(String userId);
}

