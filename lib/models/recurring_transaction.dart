import 'package:uuid/uuid.dart';

/// Enum for recurrence types
enum RecurrenceType { daily, weekly, monthly }

/// Model for recurring transactions that auto-generate at intervals
class RecurringTransaction {
  final String id;
  final String title;
  final double amount;
  final String categoryId;
  final String accountId;
  final String paymentTypeId;
  final String? notes;
  final bool isExpense;
  final RecurrenceType recurrenceType;
  final int interval; // Every N days/weeks/months
  final DateTime startDate;
  final DateTime? endDate; // null = indefinite
  final DateTime? lastGeneratedDate;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  RecurringTransaction({
    String? id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.accountId,
    required this.paymentTypeId,
    this.notes,
    this.isExpense = true,
    required this.recurrenceType,
    this.interval = 1,
    required this.startDate,
    this.endDate,
    this.lastGeneratedDate,
    this.isActive = true,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Convert to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'category_id': categoryId,
      'account_id': accountId,
      'payment_type_id': paymentTypeId,
      'notes': notes,
      'is_expense': isExpense ? 1 : 0,
      'recurrence_type': recurrenceType.name,
      'interval': interval,
      'start_date': startDate.millisecondsSinceEpoch,
      'end_date': endDate?.millisecondsSinceEpoch,
      'last_generated_date': lastGeneratedDate?.millisecondsSinceEpoch,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// Create from Map (database record)
  factory RecurringTransaction.fromMap(Map<String, dynamic> map) {
    return RecurringTransaction(
      id: map['id'],
      title: map['title'],
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'],
      accountId: map['account_id'],
      paymentTypeId: map['payment_type_id'],
      notes: map['notes'],
      isExpense: map['is_expense'] == 1,
      recurrenceType: RecurrenceType.values.firstWhere(
        (e) => e.name == map['recurrence_type'],
        orElse: () => RecurrenceType.monthly,
      ),
      interval: map['interval'] ?? 1,
      startDate: DateTime.fromMillisecondsSinceEpoch(map['start_date']),
      endDate: map['end_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['end_date'])
          : null,
      lastGeneratedDate: map['last_generated_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['last_generated_date'])
          : null,
      isActive: map['is_active'] == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }

  /// Create a copy with updated fields
  RecurringTransaction copyWith({
    String? title,
    double? amount,
    String? categoryId,
    String? accountId,
    String? paymentTypeId,
    String? notes,
    bool? isExpense,
    RecurrenceType? recurrenceType,
    int? interval,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? lastGeneratedDate,
    bool? isActive,
  }) {
    return RecurringTransaction(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      accountId: accountId ?? this.accountId,
      paymentTypeId: paymentTypeId ?? this.paymentTypeId,
      notes: notes ?? this.notes,
      isExpense: isExpense ?? this.isExpense,
      recurrenceType: recurrenceType ?? this.recurrenceType,
      interval: interval ?? this.interval,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      lastGeneratedDate: lastGeneratedDate ?? this.lastGeneratedDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  /// Calculate the next due date from a given date
  DateTime getNextDueDate(DateTime from) {
    switch (recurrenceType) {
      case RecurrenceType.daily:
        return from.add(Duration(days: interval));
      case RecurrenceType.weekly:
        return from.add(Duration(days: 7 * interval));
      case RecurrenceType.monthly:
        return DateTime(from.year, from.month + interval, from.day);
    }
  }

  /// Get the next due date (from lastGeneratedDate or startDate)
  DateTime get nextDueDate {
    final from = lastGeneratedDate ?? startDate;
    return getNextDueDate(from);
  }

  /// Check if this recurrence is due (next due date is today or past)
  bool get isDue {
    if (!isActive) return false;
    final now = DateTime.now();
    final next = nextDueDate;
    if (next.isAfter(now)) return false;
    // Check if past end date
    if (endDate != null && now.isAfter(endDate!)) return false;
    return true;
  }

  /// Check if recurrence has ended
  bool get hasEnded {
    if (endDate == null) return false;
    return DateTime.now().isAfter(endDate!);
  }

  @override
  String toString() {
    return 'RecurringTransaction{id: $id, title: $title, type: $recurrenceType, active: $isActive}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RecurringTransaction && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
