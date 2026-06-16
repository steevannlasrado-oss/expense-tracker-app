import 'package:uuid/uuid.dart';

/// Currency model for storing supported currencies
class Currency {
  final String id;
  final String name;
  final String isoCode;
  final String symbol;
  final bool isBase;

  Currency({
    String? id,
    required this.name,
    required this.isoCode,
    required this.symbol,
    this.isBase = false,
  }) : id = id ?? const Uuid().v4();

  /// Convert to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'iso_code': isoCode.toUpperCase(),
      'symbol': symbol,
      'is_base': isBase ? 1 : 0,
    };
  }

  /// Create from Map (database record)
  factory Currency.fromMap(Map<String, dynamic> map) {
    return Currency(
      id: map['id'],
      name: map['name'] ?? '',
      isoCode: map['iso_code'] ?? '',
      symbol: map['symbol'] ?? '',
      isBase: map['is_base'] == 1,
    );
  }

  /// Create a copy with updated fields
  Currency copyWith({
    String? name,
    String? isoCode,
    String? symbol,
    bool? isBase,
  }) {
    return Currency(
      id: id,
      name: name ?? this.name,
      isoCode: isoCode ?? this.isoCode,
      symbol: symbol ?? this.symbol,
      isBase: isBase ?? this.isBase,
    );
  }

  @override
  String toString() => 'Currency{iso: $isoCode, symbol: $symbol, name: $name}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Currency && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
