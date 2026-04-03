// lib/data/models/expense_model.dart
import '../../domain/entities/expense.dart';

/// Data-layer model that handles SQLite ↔ Firestore serialization.
/// Extends the domain entity — no duplication of fields.
class ExpenseModel extends Expense {
  const ExpenseModel({
    required super.id,
    required super.userId,
    required super.amount,
    required super.categoryId,
    required super.date,
    super.note,
    super.isSynced,
    required super.createdAt,
    required super.updatedAt,
  });

  // ── SQLite ────────────────────────────────────────────────────────────────

  factory ExpenseModel.fromMap(Map<String, dynamic> map) {
    return ExpenseModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
      note: map['note'] as String?,
      isSynced: (map['is_synced'] as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'amount': amount,
      'category_id': categoryId,
      'date': date.millisecondsSinceEpoch,
      'note': note,
      'is_synced': isSynced ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  // ── Firestore ─────────────────────────────────────────────────────────────

  factory ExpenseModel.fromFirestore(Map<String, dynamic> data, String docId) {
    return ExpenseModel(
      id: docId,
      userId: data['userId'] as String,
      amount: (data['amount'] as num).toDouble(),
      categoryId: data['categoryId'] as String,
      date: DateTime.fromMillisecondsSinceEpoch(data['date'] as int),
      note: data['note'] as String?,
      isSynced: true,
      createdAt: DateTime.fromMillisecondsSinceEpoch(data['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(data['updatedAt'] as int),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'amount': amount,
      'categoryId': categoryId,
      'date': date.millisecondsSinceEpoch,
      'note': note,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
    };
  }

  // ── Domain entity conversion ───────────────────────────────────────────────

  factory ExpenseModel.fromEntity(Expense entity) {
    return ExpenseModel(
      id: entity.id,
      userId: entity.userId,
      amount: entity.amount,
      categoryId: entity.categoryId,
      date: entity.date,
      note: entity.note,
      isSynced: entity.isSynced,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
