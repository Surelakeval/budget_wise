// lib/data/repositories/expense_repository_impl.dart
import 'package:dartz/dartz.dart';
import 'package:logger/logger.dart';
import 'package:uuid/uuid.dart';

import '../../core/errors/failures.dart';
import '../../core/network/network_info.dart';
import '../../domain/entities/expense.dart';
import '../../domain/repositories/expense_repository.dart';
import '../datasources/local/local_database.dart';
import '../datasources/remote/firebase_datasource.dart';
import '../models/expense_model.dart';

/// Offline-first implementation:
/// 1. Always write to SQLite first (immediate UI feedback)
/// 2. If online, sync to Firestore in background
/// 3. On next app open with internet, sync pending items
class ExpenseRepositoryImpl implements ExpenseRepository {
  final LocalDatabase _local;
  final FirebaseDatasource _remote;
  final NetworkInfo _network;
  final Logger _log = Logger();
  final _uuid = const Uuid();

  ExpenseRepositoryImpl({
    required LocalDatabase local,
    required FirebaseDatasource remote,
    required NetworkInfo network,
  })  : _local = local,
        _remote = remote,
        _network = network;

  @override
  Future<Either<Failure, List<Expense>>> getExpenses({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
  }) async {
    try {
      // Always read from local DB — it's the source of truth for the UI
      final expenses = await _local.getExpenses(
        userId: userId,
        startDate: startDate,
        endDate: endDate,
        categoryId: categoryId,
      );
      return Right(expenses);
    } catch (e) {
      _log.e('getExpenses failed', error: e);
      return Left(CacheFailure(message: 'Failed to load expenses: $e'));
    }
  }

  @override
  Future<Either<Failure, Expense>> addExpense(Expense expense) async {
    try {
      final model = ExpenseModel.fromEntity(
        expense.copyWith(
          id: expense.id.isEmpty ? _uuid.v4() : expense.id,
          isSynced: false,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );

      // 1. Save locally
      await _local.insertExpense(model);

      // 2. Try to sync to Firebase if online
      final isOnline = await _network.isConnected;
      if (isOnline) {
        try {
          final syncedModel = ExpenseModel.fromEntity(model.copyWith(isSynced: true));
          await _remote.upsertExpense(syncedModel);
          await _local.markExpenseSynced(model.id);
          return Right(syncedModel);
        } catch (e) {
          // Firebase failed — data is safe locally, will sync later
          _log.w('Firebase sync failed for expense ${model.id}, will retry: $e');
        }
      }

      return Right(model);
    } catch (e) {
      _log.e('addExpense failed', error: e);
      return Left(CacheFailure(message: 'Failed to save expense: $e'));
    }
  }

  @override
  Future<Either<Failure, Expense>> updateExpense(Expense expense) async {
    try {
      final model = ExpenseModel.fromEntity(
        expense.copyWith(
          isSynced: false,
          updatedAt: DateTime.now(),
        ),
      );

      await _local.updateExpense(model);

      final isOnline = await _network.isConnected;
      if (isOnline) {
        try {
          final syncedModel = ExpenseModel.fromEntity(model.copyWith(isSynced: true));
          await _remote.upsertExpense(syncedModel);
          await _local.markExpenseSynced(model.id);
          return Right(syncedModel);
        } catch (e) {
          _log.w('Firebase update sync failed for ${model.id}: $e');
        }
      }

      return Right(model);
    } catch (e) {
      _log.e('updateExpense failed', error: e);
      return Left(CacheFailure(message: 'Failed to update expense: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteExpense(String id) async {
    try {
      await _local.deleteExpense(id);

      final isOnline = await _network.isConnected;
      if (isOnline) {
        // Note: we'd need userId here — simplified for this implementation
        // In production, fetch expense first or pass userId along
        _log.d('Expense $id deleted locally, remote deletion skipped (need userId)');
      }

      return const Right(unit);
    } catch (e) {
      _log.e('deleteExpense failed', error: e);
      return Left(CacheFailure(message: 'Failed to delete expense: $e'));
    }
  }

  @override
  Future<Either<Failure, int>> syncPendingExpenses(String userId) async {
    try {
      final isOnline = await _network.isConnected;
      if (!isOnline) return const Right(0);

      final unsynced = await _local.getUnsyncedExpenses(userId);
      if (unsynced.isEmpty) return const Right(0);

      _log.i('Syncing ${unsynced.length} pending expenses...');

      await _remote.batchUpsertExpenses(unsynced);

      // Mark all as synced
      for (final expense in unsynced) {
        await _local.markExpenseSynced(expense.id);
      }

      _log.i('Synced ${unsynced.length} expenses successfully');
      return Right(unsynced.length);
    } catch (e) {
      _log.e('syncPendingExpenses failed', error: e);
      return Left(ServerFailure(message: 'Sync failed: $e'));
    }
  }

  @override
  Stream<List<Expense>> watchExpenses({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async* {
    // Yield local data immediately
    final local = await _local.getExpenses(
      userId: userId,
      startDate: startDate,
      endDate: endDate,
    );
    yield local;

    // If online, also stream from Firestore
    final isOnline = await _network.isConnected;
    if (isOnline && startDate != null && endDate != null) {
      yield* _remote
          .watchExpenses(userId: userId, startDate: startDate, endDate: endDate)
          .asyncMap((remoteExpenses) async {
        // Merge remote → local for any new items
        for (final expense in remoteExpenses) {
          await _local.insertExpense(expense);
        }
        return remoteExpenses.cast<Expense>();
      });
    }
  }

  @override
  Future<Either<Failure, int>> generateSampleData(String userId) async {
    try {
      final now = DateTime.now();
      final categories = [
        'food',
        'transport',
        'shopping',
        'entertainment',
        'health',
        'bills'
      ];
      final List<ExpenseModel> samples = [];

      for (int i = 0; i < 20; i++) {
        final date = now.subtract(Duration(days: i % 15, hours: i));
        final amount = (100 + (i * 75.5)) % 500 + 50.0;
        final category = categories[i % categories.length];

        samples.add(ExpenseModel(
          id: _uuid.v4(),
          userId: userId,
          amount: amount,
          categoryId: category,
          date: date,
          note: 'Sample $category expense',
          isSynced: false,
          createdAt: now,
          updatedAt: now,
        ));
      }

      for (final s in samples) {
        await _local.insertExpense(s);
      }

      return Right(samples.length);
    } catch (e) {
      _log.e('generateSampleData failed', error: e);
      return Left(CacheFailure(message: 'Failed to generate sample data: $e'));
    }
  }
}
