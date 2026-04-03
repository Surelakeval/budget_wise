// lib/core/utils/app_utils.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

// ── Currency ─────────────────────────────────────────────────────────────────

/// Formats a double to a currency string with the app's currency symbol.
/// e.g., formatCurrency(1234.5) → "₹1,234.50"
String formatCurrency(double amount, {String? symbol}) {
  final s = symbol ?? AppConstants.defaultCurrency;
  final formatter = NumberFormat('#,##0.00', 'en_IN');
  return '$s${formatter.format(amount)}';
}

/// Compact format for large numbers. e.g., 12500 → "₹12.5K"
String formatCurrencyCompact(double amount, {String? symbol}) {
  final s = symbol ?? AppConstants.defaultCurrency;
  if (amount >= 100000) return '$s${(amount / 100000).toStringAsFixed(1)}L';
  if (amount >= 1000) return '$s${(amount / 1000).toStringAsFixed(1)}K';
  return formatCurrency(amount, symbol: s);
}

// ── Date ──────────────────────────────────────────────────────────────────────

/// "Today", "Yesterday", or "12 Jan 2024"
String formatDateRelative(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(date.year, date.month, date.day);
  final diff = today.difference(target).inDays;

  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return DateFormat('EEEE').format(date); // "Monday"
  return DateFormat('d MMM yyyy').format(date);
}

String formatDateShort(DateTime date) => DateFormat('d MMM').format(date);
String formatMonth(DateTime date) => DateFormat('MMMM yyyy').format(date);
String formatDateFull(DateTime date) => DateFormat('d MMMM yyyy').format(date);
String formatTime(DateTime date) => DateFormat('h:mm a').format(date);

/// Returns first and last day of a given month
(DateTime, DateTime) monthRange(int year, int month) {
  final first = DateTime(year, month, 1);
  final last = DateTime(year, month + 1, 0, 23, 59, 59);
  return (first, last);
}

/// Checks if two dates are in the same month
bool isSameMonth(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month;

// ── Color ─────────────────────────────────────────────────────────────────────

/// Parses "#RRGGBB" hex strings to Color
Color hexToColor(String hex) {
  final cleaned = hex.replaceAll('#', '');
  return Color(int.parse('FF$cleaned', radix: 16));
}

// ── Budget math ───────────────────────────────────────────────────────────────

/// Percentage of budget used (clamped 0–∞)
double budgetUsagePercent(double spent, double budget) {
  if (budget <= 0) return 0;
  return spent / budget;
}

/// Returns the semantic color for a budget usage percentage
Color budgetStatusColor(double percent) {
  if (percent >= 1.0) return const Color(0xFFFF5757); // exceeded
  if (percent >= 0.8) return const Color(0xFFFFB347); // warning
  return const Color(0xFF00C896); // healthy
}

/// Human-readable budget status message
String budgetStatusMessage(double spent, double budget) {
  if (budget <= 0) return 'Set a budget to track spending';
  final pct = budgetUsagePercent(spent, budget);
  if (pct >= 1.0) {
    return 'Budget exceeded by ${formatCurrency(spent - budget)}';
  }
  if (pct >= 0.8) {
    return 'Only ${formatCurrency(budget - spent)} remaining';
  }
  return '${(pct * 100).toStringAsFixed(0)}% of budget used';
}

// ── Extensions ────────────────────────────────────────────────────────────────

extension StringCapitalize on String {
  String get capitalize => isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
  String get titleCase => split(' ').map((w) => w.capitalize).join(' ');
}

extension ColorWithOpacity on Color {
  Color withValues(double opacity) => withOpacity(opacity);
}

extension ContextExtensions on BuildContext {
  ThemeData get theme => Theme.of(this);
  TextTheme get textTheme => Theme.of(this).textTheme;
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  MediaQueryData get mediaQuery => MediaQuery.of(this);
  double get screenWidth => MediaQuery.of(this).size.width;
  double get screenHeight => MediaQuery.of(this).size.height;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  void showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError
            ? Theme.of(this).colorScheme.error
            : Theme.of(this).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
