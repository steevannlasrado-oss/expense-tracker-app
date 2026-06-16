/// Input validation rules for the expense tracker app.
class Validators {
  /// Maximum allowed transaction amount.
  static const double maxAmount = 999999999.0;

  /// Maximum allowed file size for attachments (10MB).
  static const int maxFileSizeBytes = 10 * 1024 * 1024;

  /// Minimum allowed date (year 2000).
  static final DateTime minDate = DateTime(2000, 1, 1);

  /// Validate transaction amount.
  /// Returns null if valid, error message if invalid.
  static String? validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Amount is required';
    }
    final amount = double.tryParse(value.trim());
    if (amount == null) {
      return 'Enter a valid number';
    }
    if (amount <= 0) {
      return 'Amount must be greater than zero';
    }
    if (amount > maxAmount) {
      return 'Amount too large (max ${maxAmount.toStringAsFixed(0)})';
    }
    return null;
  }

  /// Validate required text field.
  static String? validateRequired(String? value, {String fieldName = 'Field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  /// Validate name field (no special chars, length limit).
  static String? validateName(String? value, {String fieldName = 'Name'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    if (value.trim().length < 2) {
      return '$fieldName must be at least 2 characters';
    }
    if (value.trim().length > 50) {
      return '$fieldName must be less than 50 characters';
    }
    // Allow letters, numbers, spaces, and common punctuation
    final validRegex = RegExp(r'^[\w\s\-.,&()]+$');
    if (!validRegex.hasMatch(value.trim())) {
      return '$fieldName contains invalid characters';
    }
    return null;
  }

  /// Validate date (not before 2000, not too far in future).
  static String? validateDate(DateTime? date) {
    if (date == null) {
      return 'Date is required';
    }
    if (date.isBefore(minDate)) {
      return 'Date cannot be before year 2000';
    }
    // Allow dates up to 1 year in the future
    final maxFutureDate = DateTime.now().add(const Duration(days: 365));
    if (date.isAfter(maxFutureDate)) {
      return 'Date cannot be more than 1 year in the future';
    }
    return null;
  }

  /// Validate file size.
  static String? validateFileSize(int bytes) {
    if (bytes > maxFileSizeBytes) {
      final mb = (maxFileSizeBytes / (1024 * 1024)).toStringAsFixed(0);
      return 'File too large (max ${mb}MB)';
    }
    return null;
  }

  /// Sanitize text input (strip potentially dangerous characters).
  static String sanitize(String input) {
    // Remove any HTML/script tags
    return input
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll(RegExp(r'[<>]'), '')
        .trim();
  }
}
