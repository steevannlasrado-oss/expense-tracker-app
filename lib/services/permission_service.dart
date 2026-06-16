import 'package:permission_handler/permission_handler.dart';

/// Service to handle runtime permissions with rate-limiting.
class PermissionService {
  static DateTime? _lastRequestTime;
  static const Duration _minRequestInterval = Duration(seconds: 2);

  /// Rate-limit check to prevent abuse.
  static bool _canRequest() {
    final now = DateTime.now();
    if (_lastRequestTime != null &&
        now.difference(_lastRequestTime!) < _minRequestInterval) {
      return false;
    }
    _lastRequestTime = now;
    return true;
  }

  /// Request storage permission for backup/export (with fallback).
  /// This is the shared method used by BackupService and ExportService.
  static Future<bool> requestStoragePermission() async {
    // Try manageExternalStorage first (Android 11+)
    var status = await Permission.manageExternalStorage.status;
    if (status.isGranted) return true;
    if (_canRequest()) {
      status = await Permission.manageExternalStorage.request();
      if (status.isGranted) return true;
    }
    // Fallback for older Android
    status = await Permission.storage.status;
    if (status.isGranted) return true;
    if (_canRequest()) {
      status = await Permission.storage.request();
      return status.isGranted;
    }
    return false;
  }

  /// Request storage permission (simple version).
  static Future<PermissionStatus> requestStorage() async {
    if (!_canRequest()) return PermissionStatus.denied;
    return await Permission.storage.request();
  }

  /// Request camera permission.
  static Future<PermissionStatus> requestCamera() async {
    if (!_canRequest()) return PermissionStatus.denied;
    return await Permission.camera.request();
  }

  /// Request notification permission.
  static Future<PermissionStatus> requestNotification() async {
    if (!_canRequest()) return PermissionStatus.denied;
    return await Permission.notification.request();
  }

  /// Request photos permission.
  static Future<PermissionStatus> requestPhotos() async {
    if (!_canRequest()) return PermissionStatus.denied;
    return await Permission.photos.request();
  }

  /// Check storage permission status.
  static Future<bool> isStorageGranted() async {
    return await Permission.storage.isGranted;
  }

  /// Check camera permission status.
  static Future<bool> isCameraGranted() async {
    return await Permission.camera.isGranted;
  }

  /// Check notification permission status.
  static Future<bool> isNotificationGranted() async {
    return await Permission.notification.isGranted;
  }

  /// Check photos permission status.
  static Future<bool> isPhotosGranted() async {
    return await Permission.photos.isGranted;
  }

  /// Open app settings for manual permission management.
  static Future<void> openSettings() async {
    await openAppSettings();
  }
}