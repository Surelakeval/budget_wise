// lib/presentation/providers/providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:internet_connection_checker/internet_connection_checker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/network/network_info.dart';
import '../../data/datasources/local/local_database.dart';
import '../../data/datasources/remote/firebase_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/budget_repository_impl.dart';
import '../../data/repositories/expense_repository_impl.dart';
import '../../domain/entities/budget.dart';
import '../../domain/entities/expense.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/budget_repository.dart';
import '../../domain/repositories/expense_repository.dart';

// ── Infrastructure ────────────────────────────────────────────────────────────

final sharedPrefsProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize with ProviderScope overrides');
});

final localDatabaseProvider = Provider<LocalDatabase>((ref) {
  return LocalDatabase();
});

final firebaseDatasourceProvider = Provider<FirebaseDatasource>((ref) {
  return FirebaseDatasource();
});

final networkInfoProvider = Provider<NetworkInfo>((ref) {
  return NetworkInfoImpl(InternetConnectionChecker());
});

// ── Repositories ──────────────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl();
});

final expenseRepositoryProvider = Provider<ExpenseRepository>((ref) {
  return ExpenseRepositoryImpl(
    local: ref.read(localDatabaseProvider),
    remote: ref.read(firebaseDatasourceProvider),
    network: ref.read(networkInfoProvider),
  );
});

final budgetRepositoryProvider = Provider<BudgetRepository>((ref) {
  return BudgetRepositoryImpl(
    local: ref.read(localDatabaseProvider),
    remote: ref.read(firebaseDatasourceProvider),
    network: ref.read(networkInfoProvider),
  );
});

// ── App State ─────────────────────────────────────────────────────────────────

/// Current user ID (set after authentication)
final currentUserIdProvider = StateNotifierProvider<CurrentUserIdNotifier, String?>((ref) {
  final prefs = ref.watch(sharedPrefsProvider);
  return CurrentUserIdNotifier(prefs);
});

class CurrentUserIdNotifier extends StateNotifier<String?> {
  final SharedPreferences _prefs;
  static const _key = 'current_user_id';

  CurrentUserIdNotifier(this._prefs) : super(_prefs.getString(_key));

  void setUserId(String? id) {
    state = id;
    if (id != null) {
      _prefs.setString(_key, id);
    } else {
      _prefs.remove(_key);
    }
  }
}

/// Current month being viewed
final selectedMonthProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
});

/// App theme mode
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, bool>((ref) {
  final prefs = ref.watch(sharedPrefsProvider);
  return ThemeModeNotifier(prefs);
});

class ThemeModeNotifier extends StateNotifier<bool> {
  final SharedPreferences _prefs;

  ThemeModeNotifier(this._prefs)
      : super(_prefs.getBool(AppConstants.keyThemeMode) ?? true); // default dark

  void toggle() {
    state = !state;
    _prefs.setBool(AppConstants.keyThemeMode, state);
  }

  void setDark(bool isDark) {
    state = isDark;
    _prefs.setBool(AppConstants.keyThemeMode, isDark);
  }
}

// ── Expense Providers ─────────────────────────────────────────────────────────

/// Expenses for the selected month
final expensesProvider = FutureProvider.autoDispose<List<Expense>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return [];

  final selectedMonth = ref.watch(selectedMonthProvider);
  final repo = ref.read(expenseRepositoryProvider);

  final startDate = DateTime(selectedMonth.year, selectedMonth.month, 1);
  final endDate = DateTime(selectedMonth.year, selectedMonth.month + 1, 0, 23, 59, 59);

  final result = await repo.getExpenses(
    userId: userId,
    startDate: startDate,
    endDate: endDate,
  );

  return result.fold((_) => [], (expenses) => expenses);
});

/// Budget summary for the selected month
final budgetSummaryProvider = FutureProvider.autoDispose<BudgetSummary?>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return null;

  final selectedMonth = ref.watch(selectedMonthProvider);
  final repo = ref.read(budgetRepositoryProvider);

  final result = await repo.getBudgetSummary(
    userId: userId,
    month: selectedMonth.month,
    year: selectedMonth.year,
  );

  return result.fold((_) => null, (summary) => summary);
});

/// Monthly trend data for bar chart
final monthlyTrendProvider = FutureProvider.autoDispose<List<MonthlyStat>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return [];

  final repo = ref.read(budgetRepositoryProvider);
  final result = await repo.getMonthlyTrend(userId: userId, months: 6);

  return result.fold((_) => [], (stats) => stats);
});

/// Expenses filtered by selected category
final selectedCategoryFilterProvider = StateProvider<String?>((ref) => null);

final filteredExpensesProvider = Provider.autoDispose<AsyncValue<List<Expense>>>((ref) {
  final expenses = ref.watch(expensesProvider);
  final category = ref.watch(selectedCategoryFilterProvider);

  if (category == null) return expenses;

  return expenses.whenData(
    (list) => list.where((e) => e.categoryId == category).toList(),
  );
});

// ── Connectivity ──────────────────────────────────────────────────────────────

final isOnlineProvider = StreamProvider<bool>((ref) {
  final network = ref.read(networkInfoProvider);
  return network.onConnectivityChanged;
});
