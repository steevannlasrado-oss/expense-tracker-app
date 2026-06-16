import 'package:uuid/uuid.dart';

/// Transaction model for recording expenses, income, and transfers
class Transaction {
  final String id;
  final String title;
  final double amount;
  final String categoryId;
  final String accountId;
  final String paymentTypeId;
  final String? placeId;
  final String? eventId;
  final DateTime date;
  final String? notes;
  final bool isExpense;
  final String? transferId;
  final DateTime createdAt;
  final DateTime updatedAt;

  Transaction({
    String? id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.accountId,
    required this.paymentTypeId,
    this.placeId,
    this.eventId,
    required this.date,
    this.notes,
    this.isExpense = true,
    this.transferId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : assert(amount > 0, 'Amount must be positive'),
       assert(amount <= 999999999, 'Amount cannot exceed 999,999,999'),
       id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  bool get isTransfer => transferId != null;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category_id': categoryId,
      'account_id': accountId,
      'payment_type_id': paymentTypeId,
      'place_id': placeId,
      'event_id': eventId,
      'date': date.millisecondsSinceEpoch,
      'notes': notes,
      'is_expense': isExpense ? 1 : 0,
      'transfer_id': transferId,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'],
      title: map['title'],
      amount: map['amount']?.toDouble() ?? 0.0,
      categoryId: map['category_id'],
      accountId: map['account_id'],
      paymentTypeId: map['payment_type_id'],
      placeId: map['place_id'],
      eventId: map['event_id'],
      date: DateTime.fromMillisecondsSinceEpoch(map['date']),
      notes: map['notes'],
      isExpense: map['is_expense'] == 1,
      transferId: map['transfer_id'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }

  Transaction copyWith({
    String? title,
    double? amount,
    String? categoryId,
    String? accountId,
    String? paymentTypeId,
    String? placeId,
    String? eventId,
    DateTime? date,
    String? notes,
    bool? isExpense,
    String? transferId,
  }) {
    return Transaction(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      paymentTypeId: paymentTypeId ?? this.paymentTypeId,
      placeId: placeId ?? this.placeId,
      eventId: eventId ?? this.eventId,
      date: date ?? this.date,
      notes: notes ?? this.notes,
      isExpense: isExpense ?? this.isExpense,
      transferId: transferId ?? this.transferId,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  double get effectiveAmount => isExpense ? -amount : amount;

  bool get isExpenseTransaction => isExpense && transferId == null;

  bool get isIncomeTransaction => !isExpense && transferId == null;

  DateTime get dateOnly => DateTime(date.year, date.month, date.day);

  @override
  String toString() {
    return 'Transaction{id: $id, title: $title, amount: $amount, isExpense: $isExpense}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Transaction && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
