import 'package:intl/intl.dart';

/// Centralized date formatting utility.
/// Use these instead of hardcoded DateFormat strings everywhere.
class DateFormatter {
  static final DateFormat dateTime = DateFormat('MMM dd, yyyy - hh:mm a');
  static final DateFormat dateOnly = DateFormat('MMM dd, yyyy');
  static final DateFormat dateShort = DateFormat('MM/dd/yy');
  static final DateFormat dateIso = DateFormat('yyyy-MM-dd');
  static final DateFormat dateTimeIso = DateFormat('yyyy-MM-dd HH:mm');
  static final DateFormat monthYear = DateFormat('MMM yyyy');
  static final DateFormat yearOnly = DateFormat('yyyy');
  static final DateFormat exportTimestamp = DateFormat('yyyyMMdd_HHmmss');
  static final DateFormat filterChip = DateFormat('dd MMM yyyy');

  static String formatDateTime(DateTime date) => dateTime.format(date);
  static String formatDate(DateTime date) => dateOnly.format(date);
  static String formatDateShort(DateTime date) => dateShort.format(date);
  static String formatIso(DateTime date) => dateIso.format(date);
  static String formatMonthYear(DateTime date) => monthYear.format(date);
  static String formatYear(DateTime date) => yearOnly.format(date);
  static String formatExportTimestamp(DateTime date) => exportTimestamp.format(date);
  static String formatFilterChip(DateTime date) => filterChip.format(date);
}