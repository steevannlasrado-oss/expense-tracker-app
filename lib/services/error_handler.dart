import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Centralized error handler for logging errors locally.
/// All errors stay on device — nothing is sent to any server.
class ErrorHandler {
  static File? _logFile;
  static bool _initialized = false;

  /// Initialize the error handler (call once at app startup).
  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      _logFile = File('${dir.path}/error_log.txt');
      _initialized = true;
    } catch (_) {
      // Silently fail if we can't create log file
    }
  }

  /// Log an error to the local file.
  static Future<void> logError(
    String source,
    dynamic error,
    StackTrace? stackTrace,
  ) async {
    if (!_initialized || _logFile == null) return;
    try {
      final timestamp = DateTime.now().toIso8601String();
      final entry =
          '''
[$timestamp] $source
Error: $error
${stackTrace != null ? 'StackTrace:\n$stackTrace' : ''}
---
''';
      await _logFile!.writeAsString(entry, mode: FileMode.append);
    } catch (_) {
      // Silently fail if we can't write to log
    }
  }

  /// Get the log file contents (for debugging).
  static Future<String?> getLogContents() async {
    if (_logFile == null || !await _logFile!.exists()) return null;
    try {
      return await _logFile!.readAsString();
    } catch (_) {
      return null;
    }
  }

  /// Get the log file path.
  static String? getLogFilePath() {
    return _logFile?.path;
  }

  /// Export logs to a shareable text file in the export directory.
  /// Returns the exported file path, or null if no logs exist.
  static Future<String?> exportLogs() async {
    if (_logFile == null || !await _logFile!.exists()) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final exportDir = Directory('${dir.path}/exports');
      if (!await exportDir.exists()) {
        await exportDir.create(recursive: true);
      }
      final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);
      final exportFile = File('${exportDir.path}/error_log_$timestamp.txt');
      await _logFile!.copy(exportFile.path);
      return exportFile.path;
    } catch (_) {
      return null;
    }
  }

  /// Clear the log file.
  static Future<void> clearLog() async {
    if (_logFile == null) return;
    try {
      if (await _logFile!.exists()) {
        await _logFile!.delete();
      }
    } catch (_) {
      // Silently fail
    }
  }

  /// Get log file size in bytes.
  static Future<int> getLogSize() async {
    if (_logFile == null || !await _logFile!.exists()) return 0;
    try {
      return await _logFile!.length();
    } catch (_) {
      return 0;
    }
  }

  /// Set up global error handlers.
  static void setupGlobalHandlers() {
    // Catch Flutter framework errors
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      logError('FlutterError', details.exception, details.stack);
    };

    // Catch async errors outside Flutter framework
    PlatformDispatcher.instance.onError = (error, stack) {
      logError('PlatformError', error, stack);
      return true;
    };
  }
}
