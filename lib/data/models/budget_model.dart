// lib/data/models/budget_model.dart
import '../../domain/entities/budget.dart';

class BudgetModel extends Budget {
  const BudgetModel({
    required super.id,
    required super.userId,
    required super.amount,
    required super.month,
    required super.year,
    super.isSynced,
    required super.createdAt,
  });

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      amount: (map['amount'] as num).toDouble(),
      month: map['month'] as int,
      year: map['year'] as int,
      isSynced: (map['is_synced'] as int) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'amount': amount,
      'month': month,
      'year': year,
      'is_synced': isSynced ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  factory BudgetModel.fromFirestore(Map<String, dynamic> data, String docId) {
    return BudgetModel(
      id: docId,
      userId: data['userId'] as String,
      amount: (data['amount'] as num).toDouble(),
      month: data['month'] as int,
      year: data['year'] as int,
      isSynced: true,
      createdAt: DateTime.fromMillisecondsSinceEpoch(data['createdAt'] as int),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'amount': amount,
      'month': month,
      'year': year,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory BudgetModel.fromEntity(Budget entity) {
    return BudgetModel(
      id: entity.id,
      userId: entity.userId,
      amount: entity.amount,
      month: entity.month,
      year: entity.year,
      isSynced: entity.isSynced,
      createdAt: entity.createdAt,
    );
  }
}
