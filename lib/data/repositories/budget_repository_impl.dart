// lib/data/repositories/budget_repository_impl.dart
import 'package:dartz/dartz.dart';
import 'package:logger/logger.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors/failures.dart';
import '../../core/network/network_info.dart';
import '../../core/utils/app_utils.dart';
import '../../domain/entities/budget.dart';
import '../../domain/repositories/budget_repository.dart';
import '../datasources/local/local_database.dart';
import '../datasources/remote/firebase_datasource.dart';
import '../models/budget_model.dart';

class BudgetRepositoryImpl implements BudgetRepository {
  final LocalDatabase _local;
  final FirebaseDatasource _remote;
  final NetworkInfo _network;
  final Logger _log = Logger();
  final _uuid = const Uuid();

  BudgetRepositoryImpl({
    required LocalDatabase local,
    required FirebaseDatasource remote,
    required NetworkInfo network,
  })  : _local = local,
        _remote = remote,
        _network = network;

  @override
  Future<Either<Failure, Budget?>> getBudget({
    required String userId,
    required int month,
    required int year,
  }) async {
    try {
      final budget = await _local.getBudget(
        userId: userId,
        month: month,
        year: year,
      );
      return Right(budget);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to load budget: $e'));
    }
  }

  @override
  Future<Either<Failure, Budget>> setBudget(Budget budget) async {
    try {
      final model = BudgetModel.fromEntity(
        budget.copyWith(
          id: budget.id.isEmpty ? _uuid.v4() : budget.id,
          isSynced: false,
          createdAt: budget.createdAt,
        ),
      );

      await _local.upsertBudget(model);

      final isOnline = await _network.isConnected;
      if (isOnline) {
        try {
          await _remote.upsertBudget(
            BudgetModel.fromEntity(model.copyWith(isSynced: true)),
          );
          await _local.markBudgetSynced(model.id);
          return Right(model.copyWith(isSynced: true));
        } catch (e) {
          _log.w('Budget Firebase sync failed: $e');
        }
      }

      return Right(model);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to save budget: $e'));
    }
  }

  @override
  Future<Either<Failure, BudgetSummary>> getBudgetSummary({
    required String userId,
    required int month,
    required int year,
  }) async {
    try {
      final (startDate, endDate) = monthRange(year, month);

      // Fetch budget and expenses in parallel
      final budgetFuture = _local.getBudget(userId: userId, month: month, year: year);
      final categoryTotalsFuture = _local.getCategoryTotals(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
      );
      final trendFuture = _local.getMonthlyTotals(userId: userId, months: 6);

      final results = await Future.wait([budgetFuture, categoryTotalsFuture, trendFuture]);

      final budget = results[0] as BudgetModel?;
      final categoryTotals = results[1] as Map<String, double>;
      final rawTrend = results[2] as List<Map<String, dynamic>>;

      final totalSpent = categoryTotals.values.fold(0.0, (a, b) => a + b);

      final trend = rawTrend.map((row) {
        return MonthlyStat(
          year: int.parse(row['year'] as String),
          month: int.parse(row['month'] as String),
          totalSpent: (row['total'] as num).toDouble(),
          budget: budget?.amount ?? 0,
        );
      }).toList();

      return Right(BudgetSummary(
        budget: budget,
        totalSpent: totalSpent,
        budgetAmount: budget?.amount ?? 0,
        categoryBreakdown: categoryTotals,
        monthlyTrend: trend,
      ));
    } catch (e) {
      _log.e('getBudgetSummary failed', error: e);
      return Left(CacheFailure(message: 'Failed to compute budget summary: $e'));
    }
  }

  @override
  Future<Either<Failure, List<MonthlyStat>>> getMonthlyTrend({
    required String userId,
    int months = 6,
  }) async {
    try {
      final rows = await _local.getMonthlyTotals(userId: userId, months: months);
      final stats = rows.map((row) {
        return MonthlyStat(
          year: int.parse(row['year'] as String),
          month: int.parse(row['month'] as String),
          totalSpent: (row['total'] as num).toDouble(),
          budget: 0,
        );
      }).toList();
      return Right(stats);
    } catch (e) {
      return Left(CacheFailure(message: 'Failed to load trend data: $e'));
    }
  }
}
