// lib/domain/entities/expense.dart
import 'package:equatable/equatable.dart';

/// Core domain entity for an expense.
/// Pure Dart — no Flutter or Firebase dependencies.
class Expense extends Equatable {
  final String id;
  final String userId;
  final double amount;
  final String categoryId;
  final DateTime date;
  final String? note;
  final bool isSynced;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Expense({
    required this.id,
    required this.userId,
    required this.amount,
    required this.categoryId,
    required this.date,
    this.note,
    this.isSynced = false,
    required this.createdAt,
    required this.updatedAt,
  });

  Expense copyWith({
    String? id,
    String? userId,
    double? amount,
    String? categoryId,
    DateTime? date,
    String? note,
    bool? isSynced,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Expense(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      note: note ?? this.note,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [id, userId, amount, categoryId, date, note, isSynced];
}
