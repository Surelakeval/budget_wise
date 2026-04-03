// lib/core/utils/notification_service.dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'dart:ui';
import '../constants/app_constants.dart';
import 'app_utils.dart';

/// Handles all local push notifications.
/// Budget alerts are triggered in-app when thresholds are crossed.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    await _createChannels();
    _initialized = true;
  }

  Future<void> _createChannels() async {
    // Budget alerts channel — high importance
    const budgetChannel = AndroidNotificationChannel(
      AppConstants.budgetChannelId,
      AppConstants.budgetChannelName,
      description: 'Alerts when you reach spending thresholds',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    // Daily reminders channel — default importance
    const reminderChannel = AndroidNotificationChannel(
      AppConstants.reminderChannelId,
      AppConstants.reminderChannelName,
      description: 'Daily expense logging reminders',
      importance: Importance.defaultImportance,
    );

    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(budgetChannel);
    await androidPlugin?.createNotificationChannel(reminderChannel);
  }

  void _onNotificationTapped(NotificationResponse response) {
    // Deep-link handling — can navigate to specific screen
    // In production, use GoRouter or Navigator to handle payload
  }

  // ── Budget Alerts ─────────────────────────────────────────────────────────

  /// Call this after every expense addition/update
  Future<void> checkAndNotifyBudget({
    required double spent,
    required double budget,
    required String currency,
  }) async {
    if (budget <= 0) return;

    final percent = spent / budget;

    if (percent >= AppConstants.criticalThreshold) {
      await _showBudgetExceededNotification(spent: spent, budget: budget, currency: currency);
    } else if (percent >= AppConstants.warningThreshold) {
      await _showBudgetWarningNotification(
        spent: spent,
        budget: budget,
        percent: percent,
        currency: currency,
      );
    }
  }

  Future<void> _showBudgetWarningNotification({
    required double spent,
    required double budget,
    required double percent,
    required String currency,
  }) async {
    final remaining = budget - spent;
    await _plugin.show(
      AppConstants.budgetWarningNotifId,
      '⚠️ Budget Alert — ${(percent * 100).toStringAsFixed(0)}% Used',
      'Only ${formatCurrency(remaining, symbol: currency)} left this month. Spend wisely!',
      NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.budgetChannelId,
          AppConstants.budgetChannelName,
          importance: Importance.high,
          priority: Priority.high,
          color: const Color(0xFFFFB347),
          styleInformation: BigTextStyleInformation(
            'You have spent ${formatCurrency(spent, symbol: currency)} of your '
            '${formatCurrency(budget, symbol: currency)} budget. '
            'Only ${formatCurrency(remaining, symbol: currency)} remaining.',
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  Future<void> _showBudgetExceededNotification({
    required double spent,
    required double budget,
    required String currency,
  }) async {
    final overspent = spent - budget;
    await _plugin.show(
      AppConstants.budgetExceededNotifId,
      '🚨 Budget Exceeded!',
      'You\'ve gone ${formatCurrency(overspent, symbol: currency)} over your monthly budget.',
      NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.budgetChannelId,
          AppConstants.budgetChannelName,
          importance: Importance.max,
          priority: Priority.max,
          color: const Color(0xFFFF5757),
          styleInformation: BigTextStyleInformation(
            'Monthly budget: ${formatCurrency(budget, symbol: currency)}\n'
            'Total spent: ${formatCurrency(spent, symbol: currency)}\n'
            'Over budget by: ${formatCurrency(overspent, symbol: currency)}',
          ),
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
      ),
    );
  }

  // ── Daily Reminders ───────────────────────────────────────────────────────

  /// Schedule a daily reminder at a specified time
  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    await _plugin.cancelAll(); // Clear existing reminders first

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      AppConstants.dailyReminderNotifId,
      '📊 Log Today\'s Expenses',
      'Don\'t forget to track your spending for today!',
      scheduledDate,
      NotificationDetails(
        android: AndroidNotificationDetails(
          AppConstants.reminderChannelId,
          AppConstants.reminderChannelName,
          importance: Importance.defaultImportance,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // Repeat daily
    );
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  Future<void> cancel(int id) => _plugin.cancel(id);
}

