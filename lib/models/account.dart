import 'package:uuid/uuid.dart';

/// Account model representing different payment accounts (Wallet, Bank, Cash, etc.)
///
/// Balance logic:
/// - initialBalance: The base amount set by the user (can be edited freely)
/// - actualBalance: initialBalance + Sum(Income Transactions) - Sum(Expense Transactions)
/// - The `balance` field is kept as an alias for initialBalance for DB storage
class Account {
  final String id;
  final String name;
  final String? description;
  final String icon;
  final double initialBalance;
  final DateTime createdAt;
  final DateTime updatedAt;

  Account({
    String? id,
    required this.name,
    this.description,
    this.icon = 'account_balance_wallet',
    this.initialBalance = 0.0,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Backward-compatible alias: balance = initialBalance
  double get balance => initialBalance;

  /// Convert Account to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'icon': icon,
      'balance': initialBalance, // stored as 'balance' in DB for compatibility
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// Create Account from Map (database record)
  factory Account.fromMap(Map<String, dynamic> map) {
    return Account(
      id: map['id'],
      name: map['name'],
      description: map['description'],
      icon: map['icon'] ?? 'account_balance_wallet',
      initialBalance: map['balance']?.toDouble() ?? 0.0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }

  /// Create a copy of Account with updated fields
  Account copyWith({
    String? name,
    String? description,
    String? icon,
    double? initialBalance,
  }) {
    return Account(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      initialBalance: initialBalance ?? this.initialBalance,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'Account{id: $id, name: $name, initialBalance: $initialBalance}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Account && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
