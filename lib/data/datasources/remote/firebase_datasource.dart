// lib/data/datasources/remote/firebase_datasource.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/errors/failures.dart';
import '../../models/expense_model.dart';
import '../../models/budget_model.dart';

/// Handles all Firestore read/write operations.
/// Data path: /users/{userId}/expenses/{expenseId}
class FirebaseDatasource {
  final FirebaseFirestore _firestore;

  FirebaseDatasource({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // ── Helpers ───────────────────────────────────────────────────────────────

  CollectionReference<Map<String, dynamic>> _expensesRef(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.expensesCollection);
  }

  CollectionReference<Map<String, dynamic>> _budgetsRef(String userId) {
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(userId)
        .collection(AppConstants.budgetsCollection);
  }

  // ── Expense Operations ────────────────────────────────────────────────────

  Future<List<ExpenseModel>> getExpenses({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    Query<Map<String, dynamic>> query = _expensesRef(userId);

    if (startDate != null) {
      query = query.where('date',
          isGreaterThanOrEqualTo: startDate.millisecondsSinceEpoch);
    }
    if (endDate != null) {
      query = query.where('date',
          isLessThanOrEqualTo: endDate.millisecondsSinceEpoch);
    }

    query = query.orderBy('date', descending: true);

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => ExpenseModel.fromFirestore(doc.data(), doc.id))
        .toList();
  }

  Future<void> upsertExpense(ExpenseModel expense) async {
    await _expensesRef(expense.userId)
        .doc(expense.id)
        .set(expense.toFirestore(), SetOptions(merge: true));
  }

  Future<void> deleteExpense({
    required String userId,
    required String expenseId,
  }) async {
    await _expensesRef(userId).doc(expenseId).delete();
  }

  /// Batch-upload multiple expenses at once (for initial sync)
  Future<void> batchUpsertExpenses(List<ExpenseModel> expenses) async {
    if (expenses.isEmpty) return;

    // Firestore batch limit is 500 — chunk if necessary
    const chunkSize = 450;
    for (var i = 0; i < expenses.length; i += chunkSize) {
      final chunk = expenses.sublist(
        i,
        (i + chunkSize).clamp(0, expenses.length),
      );

      final batch = _firestore.batch();
      for (final expense in chunk) {
        final ref = _expensesRef(expense.userId).doc(expense.id);
        batch.set(ref, expense.toFirestore(), SetOptions(merge: true));
      }
      await batch.commit();
    }
  }

  /// Real-time stream of expenses for a month
  Stream<List<ExpenseModel>> watchExpenses({
    required String userId,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _expensesRef(userId)
        .where('date', isGreaterThanOrEqualTo: startDate.millisecondsSinceEpoch)
        .where('date', isLessThanOrEqualTo: endDate.millisecondsSinceEpoch)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => ExpenseModel.fromFirestore(doc.data(), doc.id))
            .toList());
  }

  // ── Budget Operations ─────────────────────────────────────────────────────

  Future<BudgetModel?> getBudget({
    required String userId,
    required int month,
    required int year,
  }) async {
    final docId = '${year}_${month.toString().padLeft(2, '0')}';
    final doc = await _budgetsRef(userId).doc(docId).get();

    if (!doc.exists || doc.data() == null) return null;
    return BudgetModel.fromFirestore(doc.data()!, doc.id);
  }

  Future<void> upsertBudget(BudgetModel budget) async {
    final docId = '${budget.year}_${budget.month.toString().padLeft(2, '0')}';
    await _budgetsRef(budget.userId)
        .doc(docId)
        .set(budget.toFirestore(), SetOptions(merge: true));
  }
}
