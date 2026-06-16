import 'package:uuid/uuid.dart';

/// Budget model for monthly category budget tracking
class Budget {
  final String id;
  final String categoryId;
  final double amount;
  final DateTime month; // First day of the budget month
  final DateTime createdAt;
  final DateTime updatedAt;

  Budget({
    String? id,
    required this.categoryId,
    required this.amount,
    required this.month,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Convert Budget to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'category_id': categoryId,
      'amount': amount,
      'month': _monthKey(month),
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// Create Budget from Map (database record)
  factory Budget.fromMap(Map<String, dynamic> map) {
    return Budget(
      id: map['id'],
      categoryId: map['category_id'],
      amount: (map['amount'] as num).toDouble(),
      month: DateTime.fromMillisecondsSinceEpoch(map['month']),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }

  /// Create a copy of Budget with updated fields
  Budget copyWith({String? categoryId, double? amount, DateTime? month}) {
    return Budget(
      id: id,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      month: month ?? this.month,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  /// Store month as first-of-month timestamp for easy querying
  static int _monthKey(DateTime dt) {
    return DateTime(dt.year, dt.month, 1).millisecondsSinceEpoch;
  }

  @override
  String toString() {
    return 'Budget{id: $id, categoryId: $categoryId, amount: $amount}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Budget && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
