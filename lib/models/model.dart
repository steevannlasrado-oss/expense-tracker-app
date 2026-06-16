import 'package:uuid/uuid.dart';

/// Model (transaction template) for quick transaction creation
class TransactionModel {
  final String id;
  final String name;
  final double? defaultAmount;
  final String? accountId;
  final String? categoryId;
  final String? paymentTypeId;
  final String? placeId;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  TransactionModel({
    String? id,
    required this.name,
    this.defaultAmount,
    this.accountId,
    this.categoryId,
    this.paymentTypeId,
    this.placeId,
    this.notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Whether this model has at least one field besides name
  bool get hasFields =>
      defaultAmount != null ||
      accountId != null ||
      categoryId != null ||
      paymentTypeId != null ||
      placeId != null ||
      (notes != null && notes!.isNotEmpty);

  /// Convert to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'default_amount': defaultAmount,
      'account_id': accountId,
      'category_id': categoryId,
      'payment_type_id': paymentTypeId,
      'place_id': placeId,
      'notes': notes,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// Create from Map (database record)
  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'],
      name: map['name'] ?? '',
      defaultAmount: map['default_amount']?.toDouble(),
      accountId: map['account_id'],
      categoryId: map['category_id'],
      paymentTypeId: map['payment_type_id'],
      placeId: map['place_id'],
      notes: map['notes'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }

  /// Create a copy with updated fields
  TransactionModel copyWith({
    String? name,
    double? defaultAmount,
    String? accountId,
    String? categoryId,
    String? paymentTypeId,
    String? placeId,
    String? notes,
  }) {
    return TransactionModel(
      id: id,
      name: name ?? this.name,
      defaultAmount: defaultAmount ?? this.defaultAmount,
      accountId: accountId ?? this.accountId,
      categoryId: categoryId ?? this.categoryId,
      paymentTypeId: paymentTypeId ?? this.paymentTypeId,
      placeId: placeId ?? this.placeId,
      notes: notes ?? this.notes,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  String toString() => 'TransactionModel{id: $id, name: $name}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is TransactionModel && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
