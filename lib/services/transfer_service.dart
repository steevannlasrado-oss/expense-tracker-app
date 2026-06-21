import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../database/transaction_database.dart';

/// Service for creating transfer transactions between accounts.
///
/// A transfer creates two linked transactions:
/// - Debit (expense) in the "From Account"
/// - Credit (income) in the "To Account"
/// Both share a common `transferId` for linkage.
class TransferService {
  final TransactionDatabase _transactionDatabase = TransactionDatabase();

  /// Create a transfer between two accounts.
  ///
  /// This atomically creates two transactions:
  /// 1. Debit: fromAccountId, isExpense=true, amount=transferAmount
  /// 2. Credit: toAccountId, isExpense=false, amount=transferAmount
  ///
  /// Both transactions share the same transferId.
  /// If the second insert fails, the first is rolled back.
  ///
  /// Returns a [TransferResult] with success status and created transactions.
  Future<TransferResult> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    required String title,
    required DateTime date,
    String? categoryId,
    String? paymentTypeId,
    String? placeId,
    String? notes,
  }) async {
    // Validation
    if (amount <= 0) {
      return TransferResult.error('Transfer amount must be greater than 0');
    }
    if (fromAccountId == toAccountId) {
      return TransferResult.error(
        'Source and destination accounts must be different',
      );
    }
    if (fromAccountId.isEmpty || toAccountId.isEmpty) {
      return TransferResult.error('Both accounts must be selected');
    }

    final transferId = const Uuid().v4();
    final now = DateTime.now();

    // Always use transfer category for transfers
    const effectiveCategoryId = transferCategoryId;
    final effectivePaymentTypeId = paymentTypeId ?? '';

    // Create debit transaction (from account)
    final debitTransaction = Transaction(
      title: title,
      amount: amount,
      categoryId: effectiveCategoryId,
      accountId: fromAccountId,
      paymentTypeId: effectivePaymentTypeId,
      placeId: placeId,
      date: date,
      notes: notes != null && notes.isNotEmpty
          ? '$notes [Transfer]'
          : '[Transfer]',
      isExpense: true,
      transferId: transferId,
      createdAt: now,
      updatedAt: now,
    );

    // Create credit transaction (to account)
    final creditTransaction = Transaction(
      title: title,
      amount: amount,
      categoryId: effectiveCategoryId,
      accountId: toAccountId,
      paymentTypeId: effectivePaymentTypeId,
      placeId: placeId,
      date: date,
      notes: notes != null && notes.isNotEmpty
          ? '$notes [Transfer]'
          : '[Transfer]',
      isExpense: false,
      transferId: transferId,
      createdAt: now,
      updatedAt: now,
    );

    // Atomic creation: insert both, rollback if second fails
    try {
      final debitId = await _transactionDatabase.insertTransaction(
        debitTransaction,
      );
      if (debitId <= 0) {
        return TransferResult.error('Failed to create debit transaction');
      }

      final creditId = await _transactionDatabase.insertTransaction(
        creditTransaction,
      );
      if (creditId <= 0) {
        // Rollback: delete the debit transaction
        await _transactionDatabase.deleteTransaction(debitTransaction.id);
        return TransferResult.error(
          'Failed to create credit transaction. Rolled back debit.',
        );
      }

      return TransferResult.success(
        debitTransaction: debitTransaction,
        creditTransaction: creditTransaction,
      );
    } catch (e) {
      // Attempt rollback on any error
      try {
        await _transactionDatabase.deleteTransaction(debitTransaction.id);
      } catch (_) {
        // Best-effort rollback
      }
      return TransferResult.error('Transfer failed: $e');
    }
  }

  /// Delete a transfer (both sides) by transferId.
  /// Returns true if at least one transaction was deleted.
  Future<bool> deleteTransfer(String transferId) async {
    try {
      // Get all transactions with this transferId
      final allTx = await _transactionDatabase.getAllTransactions();
      final transferTxs = allTx
          .where((t) => t.transferId == transferId)
          .toList();

      bool anyDeleted = false;
      for (final tx in transferTxs) {
        final result = await _transactionDatabase.deleteTransaction(tx.id);
        if (result > 0) anyDeleted = true;
      }
      return anyDeleted;
    } catch (e) {
      return false;
    }
  }

  /// Update an existing transfer (both sides).
  /// Takes the debit and credit transaction IDs and updates both.
  Future<TransferResult> updateTransfer({
    required String debitTransactionId,
    required String creditTransactionId,
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    required String title,
    required DateTime date,
    String? categoryId,
    String? paymentTypeId,
    String? placeId,
    String? notes,
  }) async {
    // Validation
    if (amount <= 0) {
      return TransferResult.error('Transfer amount must be greater than 0');
    }
    if (fromAccountId == toAccountId) {
      return TransferResult.error(
        'Source and destination accounts must be different',
      );
    }

    final now = DateTime.now();
    const effectiveCategoryId = transferCategoryId;
    final effectivePaymentTypeId = paymentTypeId ?? '';

    // Get the existing transactions to preserve transferId
    final allTx = await _transactionDatabase.getAllTransactions();
    final existingDebit = allTx.firstWhere((t) => t.id == debitTransactionId);
    final transferId = existingDebit.transferId;

    // Update debit transaction (from account)
    final updatedDebit = Transaction(
      id: debitTransactionId,
      title: title,
      amount: amount,
      categoryId: effectiveCategoryId,
      accountId: fromAccountId,
      paymentTypeId: effectivePaymentTypeId,
      placeId: placeId,
      date: date,
      notes: notes != null && notes.isNotEmpty
          ? '$notes [Transfer]'
          : '[Transfer]',
      isExpense: true,
      transferId: transferId,
      createdAt: existingDebit.createdAt,
      updatedAt: now,
    );

    // Update credit transaction (to account)
    final existingCredit = allTx.firstWhere((t) => t.id == creditTransactionId);
    final updatedCredit = Transaction(
      id: creditTransactionId,
      title: title,
      amount: amount,
      categoryId: effectiveCategoryId,
      accountId: toAccountId,
      paymentTypeId: effectivePaymentTypeId,
      placeId: placeId,
      date: date,
      notes: notes != null && notes.isNotEmpty
          ? '$notes [Transfer]'
          : '[Transfer]',
      isExpense: false,
      transferId: transferId,
      createdAt: existingCredit.createdAt,
      updatedAt: now,
    );

    try {
      await _transactionDatabase.updateTransaction(updatedDebit);
      await _transactionDatabase.updateTransaction(updatedCredit);

      return TransferResult.success(
        debitTransaction: updatedDebit,
        creditTransaction: updatedCredit,
      );
    } catch (e) {
      return TransferResult.error('Failed to update transfer: $e');
    }
  }
}

/// Result of a transfer operation.
class TransferResult {
  final bool success;
  final String? error;
  final Transaction? debitTransaction;
  final Transaction? creditTransaction;

  TransferResult._({
    required this.success,
    this.error,
    this.debitTransaction,
    this.creditTransaction,
  });

  factory TransferResult.success({
    required Transaction debitTransaction,
    required Transaction creditTransaction,
  }) {
    return TransferResult._(
      success: true,
      debitTransaction: debitTransaction,
      creditTransaction: creditTransaction,
    );
  }

  factory TransferResult.error(String error) {
    return TransferResult._(success: false, error: error);
  }
}

