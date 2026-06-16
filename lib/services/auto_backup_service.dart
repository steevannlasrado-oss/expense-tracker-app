import 'package:shared_preferences/shared_preferences.dart';
import 'backup_service.dart';

/// Service for managing auto-backup settings.
///
/// Note: Background scheduling requires WorkManager which has compatibility
/// issues with newer Flutter SDKs. This service persists settings so that
/// auto-backup can be triggered on app launch or manually.
class AutoBackupService {
  // SharedPreferences keys
  static const String _keyEnabled = 'auto_backup_enabled';
  static const String _keyFrequency = 'auto_backup_frequency';
  static const String _keyLastBackup = 'auto_backup_last';
  static const String _keyKeepCount = 'auto_backup_keep_count';

  /// Check if auto-backup is enabled
  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyEnabled) ?? false;
  }

  /// Get current frequency setting
  static Future<String> getFrequency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyFrequency) ?? 'weekly';
  }

  /// Get keep count setting
  static Future<int> getKeepCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyKeepCount) ?? 5;
  }

  /// Get last backup timestamp
  static Future<DateTime?> getLastBackupTime() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_keyLastBackup);
    if (timestamp == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(timestamp);
  }

  /// Enable auto-backup with specified frequency
  static Future<void> enable(String frequency, {int keepCount = 5}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, true);
    await prefs.setString(_keyFrequency, frequency);
    await prefs.setInt(_keyKeepCount, keepCount);
  }

  /// Disable auto-backup
  static Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, false);
  }

  /// Check if auto-backup should run based on frequency settings
  static Future<bool> shouldRunBackup() async {
    final enabled = await isEnabled();
    if (!enabled) return false;

    final lastBackup = await getLastBackupTime();
    if (lastBackup == null) return true;

    final frequency = await getFrequency();
    final interval = _getIntervalDays(frequency);
    final daysSinceLastBackup = DateTime.now().difference(lastBackup).inDays;

    return daysSinceLastBackup >= interval;
  }

  /// Execute auto-backup if needed (call this on app startup)
  static Future<void> executeBackupIfNeeded() async {
    if (await shouldRunBackup()) {
      try {
        final backupService = BackupService();
        await backupService.createBackup();

        // Delete old backups
        final keepCount = await getKeepCount();
        await backupService.deleteOldBackups(keepCount: keepCount);

        // Update last backup time
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(
          _keyLastBackup,
          DateTime.now().millisecondsSinceEpoch,
        );
      } catch (e) {
        // ignore: avoid_print
        print('Auto-backup failed: $e');
      }
    }
  }

  /// Convert frequency string to interval in days
  static int _getIntervalDays(String frequency) {
    switch (frequency) {
      case 'daily':
        return 1;
      case 'weekly':
        return 7;
      case 'monthly':
        return 30;
      default:
        return 7;
    }
  }
}
