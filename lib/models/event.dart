import 'package:uuid/uuid.dart';

/// Event model for grouping transactions by time periods (e.g., "Travel to Goa")
class Event {
  final String id;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final String? note;
  final DateTime createdAt;
  final DateTime updatedAt;

  Event({
    String? id,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.note,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now(),
       updatedAt = updatedAt ?? DateTime.now();

  /// Whether a given date falls within this event's date range
  bool containsDate(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    final startOnly = DateTime(startDate.year, startDate.month, startDate.day);
    final endOnly = DateTime(endDate.year, endDate.month, endDate.day);
    return !dateOnly.isBefore(startOnly) && !dateOnly.isAfter(endOnly);
  }

  /// Formatted date range string
  String get dateRangeString {
    final start = '${startDate.day}/${startDate.month}/${startDate.year}';
    final end = '${endDate.day}/${endDate.month}/${endDate.year}';
    return '$start - $end';
  }

  /// Convert to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'start_date': startDate.millisecondsSinceEpoch,
      'end_date': endDate.millisecondsSinceEpoch,
      'note': note,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  /// Create from Map (database record)
  factory Event.fromMap(Map<String, dynamic> map) {
    return Event(
      id: map['id'],
      name: map['name'] ?? '',
      startDate: DateTime.fromMillisecondsSinceEpoch(map['start_date']),
      endDate: DateTime.fromMillisecondsSinceEpoch(map['end_date']),
      note: map['note'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(map['updated_at']),
    );
  }

  /// Create a copy with updated fields
  Event copyWith({
    String? name,
    DateTime? startDate,
    DateTime? endDate,
    String? note,
  }) {
    return Event(
      id: id,
      name: name ?? this.name,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      note: note ?? this.note,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  @override
  String toString() =>
      'Event{id: $id, name: $name, startDate: $startDate, endDate: $endDate}';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Event && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
