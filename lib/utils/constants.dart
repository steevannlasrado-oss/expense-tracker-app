/// App-wide constants for the expense tracker.
class AppConstants {
  // Database
  static const String databaseName = 'expense_tracker.db';
  static const int databaseVersion = 8;

  // Pagination
  static const int defaultPageSize = 50;
  static const int maxPageSize = 200;

  // File limits
  static const int maxAttachmentSizeBytes = 10 * 1024 * 1024; // 10MB
  static const int maxAttachmentsPerTransaction = 5;

  // Date limits
  static final DateTime minDate = DateTime(2000, 1, 1);
  static final DateTime maxDate = DateTime.now().add(const Duration(days: 365));

  // Amount limits
  static const double minAmount = 0.01;
  static const double maxAmount = 999999999.0;

  // Text limits
  static const int maxNameLength = 50;
  static const int maxDescriptionLength = 200;
  static const int maxNoteLength = 500;

  // Backup
  static const int maxBackupFiles = 10;
  static const Duration backupRetention = Duration(days: 90);

  // UI
  static const Duration snackBarDuration = Duration(seconds: 3);
  static const Duration animationDuration = Duration(milliseconds: 300);
}
