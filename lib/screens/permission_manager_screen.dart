import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

/// Permission Manager screen showing app permissions with toggle controls.
class PermissionManagerScreen extends StatefulWidget {
  const PermissionManagerScreen({super.key});

  @override
  State<PermissionManagerScreen> createState() =>
      _PermissionManagerScreenState();
}

class _PermissionManagerScreenState extends State<PermissionManagerScreen> {
  Map<Permission, PermissionStatus> _permissions = {};

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final permissions = [
      Permission.camera,
      Permission.storage,
      Permission.photos,
      Permission.location,
    ];

    Map<Permission, PermissionStatus> statuses = {};
    for (final permission in permissions) {
      statuses[permission] = await permission.status;
    }

    if (mounted) {
      setState(() {
        _permissions = statuses;
      });
    }
  }

  Future<void> _togglePermission(Permission permission) async {
    final status = _permissions[permission];

    if (status?.isGranted ?? false) {
      // Open app settings to revoke
      final shouldOpen = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Revoke Permission'),
          content: Text(
            'To revoke ${_getPermissionName(permission)}, please go to App Settings.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Open Settings'),
            ),
          ],
        ),
      );

      if (shouldOpen == true) {
        await openAppSettings();
        _checkPermissions();
      }
    } else {
      // Request permission
      final result = await permission.request();
      if (mounted) {
        setState(() {
          _permissions[permission] = result;
        });

        if (result.isPermanentlyDenied) {
          _showSettingsDialog(permission);
        }
      }
    }
  }

  void _showSettingsDialog(Permission permission) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Permission Required'),
        content: Text(
          '${_getPermissionName(permission)} permission is permanently denied. '
          'Please enable it in App Settings.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );
  }

  String _getPermissionName(Permission permission) {
    switch (permission) {
      case Permission.camera:
        return 'Camera';
      case Permission.storage:
        return 'Storage';
      case Permission.photos:
        return 'Photos';
      case Permission.location:
        return 'Location';
      default:
        return permission.toString();
    }
  }

  IconData _getPermissionIcon(Permission permission) {
    switch (permission) {
      case Permission.camera:
        return Icons.camera_alt;
      case Permission.storage:
        return Icons.folder;
      case Permission.photos:
        return Icons.photo_library;
      case Permission.location:
        return Icons.location_on;
      default:
        return Icons.security;
    }
  }

  String _getPermissionDescription(Permission permission) {
    switch (permission) {
      case Permission.camera:
        return 'Take photos of receipts and attach to transactions';
      case Permission.storage:
        return 'Save and read backup files';
      case Permission.photos:
        return 'Select images from gallery for attachments';
      case Permission.location:
        return 'Tag transactions with location (optional)';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Permissions')),
      body: _permissions.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Manage app permissions. Some features may not work correctly if permissions are denied.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ..._permissions.entries.map((entry) {
                  final permission = entry.key;
                  final status = entry.value;
                  final isGranted = status.isGranted;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Icon(
                        _getPermissionIcon(permission),
                        color: isGranted
                            ? Colors.green
                            : Theme.of(context).colorScheme.outline,
                      ),
                      title: Text(_getPermissionName(permission)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_getPermissionDescription(permission)),
                          const SizedBox(height: 4),
                          Text(
                            isGranted ? 'Granted' : 'Denied',
                            style: TextStyle(
                              color: isGranted ? Colors.green : Colors.orange,
                              fontWeight: FontWeight.w500,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      trailing: Switch(
                        value: isGranted,
                        onChanged: (_) => _togglePermission(permission),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.settings),
                    title: const Text('Open App Settings'),
                    subtitle: const Text(
                      'Manage all permissions in system settings',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => openAppSettings(),
                  ),
                ),
              ],
            ),
    );
  }
}
