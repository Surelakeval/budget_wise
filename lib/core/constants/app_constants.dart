// lib/core/constants/app_constants.dart

/// App-wide constants for strings, keys, and configuration values.
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'BudgetWise';
  static const String appVersion = '1.0.0';

  // SharedPreferences Keys
  static const String keyMonthlyBudget = 'monthly_budget';
  static const String keyUserId = 'user_id';
  static const String keyThemeMode = 'theme_mode';
  static const String keyOnboardingDone = 'onboarding_done';
  static const String keyCurrency = 'currency';
  static const String keyLastSyncTime = 'last_sync_time';

  // Database
  static const String dbName = 'budget_wise.db';
  static const int dbVersion = 1;
  static const String expensesTable = 'expenses';
  static const String budgetsTable = 'budgets';
  static const String categoriesTable = 'categories';

  // Firebase Collections
  static const String usersCollection = 'users';
  static const String expensesCollection = 'expenses';
  static const String budgetsCollection = 'budgets';

  // Alert Thresholds
  static const double warningThreshold = 0.80; // 80%
  static const double criticalThreshold = 1.00; // 100%

  // Notification IDs
  static const int budgetWarningNotifId = 1001;
  static const int budgetExceededNotifId = 1002;
  static const int dailyReminderNotifId = 1003;

  // Notification Channels
  static const String budgetChannelId = 'budget_alerts';
  static const String budgetChannelName = 'Budget Alerts';
  static const String reminderChannelId = 'daily_reminders';
  static const String reminderChannelName = 'Daily Reminders';

  // Default values
  static const String defaultCurrency = '₹';
  static const double defaultBudget = 10000.0;

  // Animation durations
  static const Duration shortAnim = Duration(milliseconds: 200);
  static const Duration mediumAnim = Duration(milliseconds: 400);
  static const Duration longAnim = Duration(milliseconds: 600);

  // Pagination
  static const int pageSize = 20;
}

/// Expense categories with icons and colors
class ExpenseCategories {
  ExpenseCategories._();

  static const List<CategoryInfo> all = [
    CategoryInfo(id: 'food', label: 'Food & Dining', icon: '🍔', colorHex: '#FF6B6B'),
    CategoryInfo(id: 'travel', label: 'Travel', icon: '✈️', colorHex: '#4ECDC4'),
    CategoryInfo(id: 'bills', label: 'Bills & Utilities', icon: '⚡', colorHex: '#FFE66D'),
    CategoryInfo(id: 'shopping', label: 'Shopping', icon: '🛍️', colorHex: '#A29BFE'),
    CategoryInfo(id: 'health', label: 'Health & Fitness', icon: '💊', colorHex: '#6BCB77'),
    CategoryInfo(id: 'entertainment', label: 'Entertainment', icon: '🎮', colorHex: '#FF9A3C'),
    CategoryInfo(id: 'education', label: 'Education', icon: '📚', colorHex: '#74B9FF'),
    CategoryInfo(id: 'savings', label: 'Savings', icon: '💰', colorHex: '#55EFC4'),
    CategoryInfo(id: 'rent', label: 'Rent & Housing', icon: '🏠', colorHex: '#FD79A8'),
    CategoryInfo(id: 'other', label: 'Other', icon: '📦', colorHex: '#B2BEC3'),
  ];

  static CategoryInfo fromId(String id) {
    return all.firstWhere(
      (c) => c.id == id,
      orElse: () => all.last,
    );
  }
}

class CategoryInfo {
  final String id;
  final String label;
  final String icon;
  final String colorHex;

  const CategoryInfo({
    required this.id,
    required this.label,
    required this.icon,
    required this.colorHex,
  });
}
