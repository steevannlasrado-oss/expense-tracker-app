import 'package:uuid/uuid.dart';

/// Enum for category types
enum CategoryType { income, expense }

/// Special category ID for internal system categories
const String transferCategoryId = 'internal_transfer_category';

/// Category model for organizing transactions (Income, Expense with child categories)
class Category {
  final String id;
  final String name;
  final String? description;
  final CategoryType type;
  final String icon;
  final String color;
  final String? parentId;
  final bool isInternal; // Internal categories are hidden from normal selection
  final DateTime createdAt;
  final DateTime updatedAt;

  Category({
    String? id,
    required this.name,
    this.description,
    required this.type,
    this.icon = 'category',
    this.color = '#2196F3',
    this.parentId,
    this.isInternal = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Convert Category to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'type': type.name,
      'icon': icon,
      'color': color,
      'parent_id': parentId,
      'is_internal': isInternal ? 1 : 0,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// Create Category from Map (database record)
  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'],
      name: map['name'],
      description: map['description'],
      type: CategoryType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => CategoryType.expense,
      ),
      icon: map['icon'] ?? 'category',
      color: map['color'] ?? '#2196F3',
      parentId: map['parent_id'],
      isInternal: (map['is_internal'] ?? 0) == 1,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }

  /// Create a copy of Category with updated fields
  Category copyWith({
    String? name,
    String? description,
    CategoryType? type,
    String? icon,
    String? color,
    String? parentId,
    bool? isInternal,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      parentId: parentId ?? this.parentId,
      isInternal: isInternal ?? this.isInternal,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  /// Check if this is a root category (no parent)
  bool get isRootCategory => parentId == null;

  /// Check if this is an income category
  bool get isIncome => type == CategoryType.income;

  /// Check if this is an expense category
  bool get isExpense => type == CategoryType.expense;

  /// Check if this is the transfer category
  bool get isTransferCategory => id == transferCategoryId;

  @override
  String toString() {
    return 'Category{id: $id, name: $name, type: $type}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Category && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
