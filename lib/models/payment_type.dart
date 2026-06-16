import 'package:uuid/uuid.dart';

/// PaymentType model for different payment methods (Cash, Card, UPI, etc.)
class PaymentType {
  final String id;
  final String name;
  final String? description;
  final String icon;
  final DateTime createdAt;
  final DateTime updatedAt;

  PaymentType({
    String? id,
    required this.name,
    this.description,
    this.icon = 'payment',
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Convert PaymentType to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'icon': icon,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// Create PaymentType from Map (database record)
  factory PaymentType.fromMap(Map<String, dynamic> map) {
    return PaymentType(
      id: map['id'],
      name: map['name'],
      description: map['description'],
      icon: map['icon'] ?? 'payment',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }

  /// Create a copy of PaymentType with updated fields
  PaymentType copyWith({String? name, String? description, String? icon}) {
    return PaymentType(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'PaymentType{id: $id, name: $name}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PaymentType && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
