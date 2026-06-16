import 'package:uuid/uuid.dart';

/// Attachment model for transaction images/files
class Attachment {
  final String id;
  final String transactionId;
  final String filePath;
  final String type; // 'image', 'file'
  final String? fileName;
  final int? fileSize;
  final DateTime createdAt;

  Attachment({
    String? id,
    required this.transactionId,
    required this.filePath,
    required this.type,
    this.fileName,
    this.fileSize,
    DateTime? createdAt,
  }) : id = id ?? const Uuid().v4(),
       createdAt = createdAt ?? DateTime.now();

  /// Supported attachment types
  static const List<String> supportedTypes = ['image', 'file'];

  /// Check if the attachment type is supported
  static bool isValidType(String type) => supportedTypes.contains(type);

  /// Get file extension from file path
  static String getFileExtension(String filePath) {
    final lastDot = filePath.lastIndexOf('.');
    if (lastDot == -1) return '';
    return filePath.substring(lastDot + 1).toLowerCase();
  }

  /// Determine attachment type from file extension
  static String getTypeFromExtension(String filePath) {
    final ext = getFileExtension(filePath);
    const imageExtensions = [
      'jpg',
      'jpeg',
      'png',
      'gif',
      'bmp',
      'webp',
      'heic',
      'heif',
    ];
    if (imageExtensions.contains(ext)) return 'image';
    return 'file';
  }

  /// Convert Attachment to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'file_path': filePath,
      'type': type,
      'file_name': fileName,
      'file_size': fileSize,
      'created_at': createdAt.millisecondsSinceEpoch,
    };
  }

  /// Create Attachment from Map (database record)
  factory Attachment.fromMap(Map<String, dynamic> map) {
    return Attachment(
      id: map['id'],
      transactionId: map['transaction_id'],
      filePath: map['file_path'],
      type: map['type'],
      fileName: map['file_name'],
      fileSize: map['file_size'],
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at']),
    );
  }

  @override
  String toString() {
    return 'Attachment{id: $id, transactionId: $transactionId, filePath: $filePath}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Attachment && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
