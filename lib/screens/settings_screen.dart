// ignore_for_file: use_build_context_synchronously, deprecated_member_use
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/theme_provider.dart';
import '../providers/currency_provider.dart';
import '../services/backup_service.dart';
import '../services/auto_backup_service.dart';
import '../services/csv_import_service.dart';
import '../services/initial_setup_service.dart';
import 'budgets_screen.dart';
import 'export_dialog.dart';
import 'currency_screen.dart';
import 'payment_types_screen.dart';
import 'places_screen.dart';
import 'recurring_transactions_screen.dart';
import 'events_list_screen.dart';
import 'models_list_screen.dart';
import 'privacy_policy_screen.dart';
import 'terms_of_service_screen.dart';
import 'gdpr_ccpa_compliance_screen.dart';
import 'infrastructure_screen.dart';
import 'permission_manager_screen.dart';
import 'support_screen.dart';
import 'startup_guide_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isBackingUp = false;
  bool _isRestoring = false;
  bool _isImporting = false;

  static const String _groupByKey = 'group_transactions_by';
  String _groupBy = 'day';
  String? _backupFolderPath;

  @override
  void initState() {
    super.initState();
    _loadGroupBy();
    _loadBackupFolder();
  }

  Future<void> _loadGroupBy() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _groupBy = prefs.getString(_groupByKey) ?? 'day';
    });
  }

  Future<void> _setGroupBy(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_groupByKey, value);
    setState(() {
      _groupBy = value;
    });
  }

  Future<void> _loadBackupFolder() async {
    final path = await BackupService.getCustomBackupPath();
    if (mounted) {
      setState(() {
        _backupFolderPath = path;
      });
    }
  }

  Future<void> _selectBackupFolder() async {
    final selectedPath = await FilePicker.platform.getDirectoryPath();
    if (selectedPath != null) {
      await BackupService.setCustomBackupPath(selectedPath);
      if (mounted) {
        setState(() {
          _backupFolderPath = selectedPath;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup folder: $selectedPath'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  Future<void> _clearBackupFolder() async {
    await BackupService.clearCustomBackupPath();
    if (mounted) {
      setState(() {
        _backupFolderPath = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reset to Documents/ExpenseTracker'),
          backgroundColor: Colors.blue,
        ),
      );
    }
  }

  String _getGroupByText(String value) {
    switch (value) {
      case 'day':
        return 'Day';
      case 'month':
        return 'Month';
      case 'year':
        return 'Year';
      default:
        return 'Day';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          _buildThemeSection(context),
          const Divider(),
          _buildBackupSection(context),
          const Divider(),
          _buildDataSection(context),
          const Divider(),
          _buildManageSection(context),
          const Divider(),
          _buildPrivacySecuritySection(context),
          const Divider(),
          _buildInfrastructureSection(context),
          const Divider(),
          _buildAboutSection(context),
        ],
      ),
    );
  }

  Widget _buildThemeSection(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Appearance',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.brightness_6),
              title: const Text('Theme'),
              subtitle: Text(_getThemeModeText(themeProvider.themeMode)),
              trailing: DropdownButton<ThemeMode>(
                value: themeProvider.themeMode,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: ThemeMode.light,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.light_mode, size: 20),
                        SizedBox(width: 8),
                        Text('Light'),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.dark,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.dark_mode, size: 20),
                        SizedBox(width: 8),
                        Text('Dark'),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: ThemeMode.system,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_mode, size: 20),
                        SizedBox(width: 8),
                        Text('System'),
                      ],
                    ),
                  ),
                ],
                onChanged: (ThemeMode? mode) {
                  if (mode != null) {
                    themeProvider.setThemeMode(mode);
                  }
                },
              ),
            ),
            ListTile(
              leading: const Icon(Icons.view_day),
              title: const Text('Group Transactions By'),
              subtitle: Text(_getGroupByText(_groupBy)),
              trailing: DropdownButton<String>(
                value: _groupBy,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                    value: 'day',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.today, size: 20),
                        SizedBox(width: 8),
                        Text('Day'),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'month',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.calendar_view_month, size: 20),
                        SizedBox(width: 8),
                        Text('Month'),
                      ],
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'year',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.date_range, size: 20),
                        SizedBox(width: 8),
                        Text('Year'),
                      ],
                    ),
                  ),
                ],
                onChanged: (String? value) {
                  if (value != null) {
                    _setGroupBy(value);
                  }
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBackupSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Backup & Restore',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        ListTile(
          leading: _isBackingUp
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.backup),
          title: const Text('Backup Now'),
          subtitle: Text(
            _backupFolderPath != null
                ? 'Save to: $_backupFolderPath'
                : 'Create a full backup of all data',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: _isBackingUp || _isRestoring
              ? null
              : () => _performBackup(context),
        ),
        ListTile(
          leading: _isRestoring
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.restore),
          title: const Text('Restore'),
          subtitle: Text(
            _backupFolderPath != null
                ? 'From: $_backupFolderPath'
                : 'Restore from a backup file',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: _isBackingUp || _isRestoring
              ? null
              : () => _performRestore(context),
        ),
        ListTile(
          leading: const Icon(Icons.folder_open),
          title: const Text('Select Backup Folder'),
          subtitle: Text(
            _backupFolderPath != null
                ? _backupFolderPath!
                : 'Documents/ExpenseTracker (tap to change)',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => _selectBackupFolder(),
        ),
        if (_backupFolderPath != null)
          ListTile(
            leading: const Icon(Icons.folder_off, color: Colors.orange),
            title: const Text('Clear Backup Folder'),
            subtitle: const Text('Reset to Documents/ExpenseTracker'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _clearBackupFolder(),
          ),
        const Divider(height: 8),
        FutureBuilder<bool>(
          future: AutoBackupService.isEnabled(),
          builder: (context, snapshot) {
            final isEnabled = snapshot.data ?? false;
            return SwitchListTile(
              secondary: const Icon(Icons.autorenew),
              title: const Text('Auto-Backup'),
              subtitle: Text(
                _backupFolderPath != null
                    ? 'Auto-backup to chosen folder'
                    : 'Automatically backup on a schedule',
              ),
              value: isEnabled,
              onChanged: (value) async {
                if (value) {
                  await _showAutoBackupDialog(context);
                } else {
                  await AutoBackupService.disable();
                  if (mounted) setState(() {});
                }
              },
            );
          },
        ),
        FutureBuilder<bool>(
          future: AutoBackupService.isEnabled(),
          builder: (context, snapshot) {
            final isEnabled = snapshot.data ?? false;
            if (!isEnabled) return const SizedBox.shrink();
            return FutureBuilder<String>(
              future: AutoBackupService.getFrequency(),
              builder: (context, freqSnapshot) {
                final frequency = freqSnapshot.data ?? 'weekly';
                return ListTile(
                  leading: const Icon(Icons.schedule),
                  title: const Text('Backup Frequency'),
                  subtitle: Text(_getFrequencyText(frequency)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showFrequencyDialog(context, frequency),
                );
              },
            );
          },
        ),
        FutureBuilder<DateTime?>(
          future: AutoBackupService.getLastBackupTime(),
          builder: (context, snapshot) {
            final lastBackup = snapshot.data;
            String subtitle;
            if (lastBackup == null) {
              subtitle = 'Never';
            } else {
              final formatted = DateFormat(
                'MMM dd, yyyy - hh:mm a',
              ).format(lastBackup);
              final daysAgo = DateTime.now().difference(lastBackup).inDays;
              if (daysAgo == 0) {
                subtitle =
                    'Today at ${DateFormat('hh:mm a').format(lastBackup)}';
              } else if (daysAgo == 1) {
                subtitle = 'Yesterday';
              } else {
                subtitle = '$daysAgo days ago ($formatted)';
              }
            }
            return ListTile(
              leading: const Icon(Icons.history),
              title: const Text('Last Backup'),
              subtitle: Text(subtitle),
            );
          },
        ),
        FutureBuilder<List<BackupInfo>>(
          future: BackupService().getBackupList(),
          builder: (context, snapshot) {
            final backups = snapshot.data ?? [];
            if (backups.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'No backups yet. Tap "Backup Now" to create one.',
                  style: TextStyle(color: Colors.grey),
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Text(
                    'Available Backups',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                ...backups.take(5).map((backup) {
                  final dateStr = DateFormat(
                    'MMM dd, yyyy - hh:mm a',
                  ).format(backup.createdAt);
                  return ListTile(
                    leading: const Icon(Icons.folder_zip),
                    title: Text(backup.fileName),
                    subtitle: Text('$dateStr \u2022 ${backup.formattedSize}'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _deleteBackup(context, backup),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _performBackup(BuildContext context) async {
    setState(() => _isBackingUp = true);
    try {
      final backupService = BackupService();
      final file = await backupService.createBackup();
      if (mounted) {
        setState(() => _isBackingUp = false);
        final folderName = _backupFolderPath ?? 'app storage';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Backup saved to: $folderName\nFile: ${file.path.split('/').last}',
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isBackingUp = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup failed: $e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _performBackup(context),
            ),
          ),
        );
      }
    }
  }

  Future<void> _performRestore(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip', 'json'],
      );
      if (result == null || result.files.isEmpty) return;
      final filePath = result.files.first.path;
      if (filePath == null) return;
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Restore Backup'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'This will replace all current data with the backup data. '
                'This action cannot be undone.',
              ),
              const SizedBox(height: 16),
              Text(
                'File: ${result.files.first.name}',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              Text(
                'Size: ${_formatFileSize(result.files.first.size)}',
                style: TextStyle(color: Theme.of(context).colorScheme.outline),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      setState(() => _isRestoring = true);
      final backupService = BackupService();
      await backupService.restoreBackup(filePath);
      if (mounted) {
        setState(() => _isRestoring = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Restored from: ${filePath.split('/').last}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRestoring = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Restore failed: $e'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _performRestore(context),
            ),
          ),
        );
      }
    }
  }

  Future<void> _deleteBackup(BuildContext context, BackupInfo backup) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Backup'),
        content: Text('Delete "${backup.fileName}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await File(backup.filePath).delete();
        if (mounted) setState(() {});
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete backup: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _showAutoBackupDialog(BuildContext context) async {
    String selectedFrequency = 'weekly';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Enable Auto-Backup'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Choose backup frequency:'),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Daily'),
                subtitle: const Text('Backup every day'),
                leading: Radio<String>(
                  value: 'daily',
                  groupValue: selectedFrequency,
                  onChanged: (v) =>
                      setDialogState(() => selectedFrequency = v!),
                ),
                onTap: () => setDialogState(() => selectedFrequency = 'daily'),
              ),
              ListTile(
                title: const Text('Weekly'),
                subtitle: const Text('Backup every week'),
                leading: Radio<String>(
                  value: 'weekly',
                  groupValue: selectedFrequency,
                  onChanged: (v) =>
                      setDialogState(() => selectedFrequency = v!),
                ),
                onTap: () => setDialogState(() => selectedFrequency = 'weekly'),
              ),
              ListTile(
                title: const Text('Monthly'),
                subtitle: const Text('Backup every month'),
                leading: Radio<String>(
                  value: 'monthly',
                  groupValue: selectedFrequency,
                  onChanged: (v) =>
                      setDialogState(() => selectedFrequency = v!),
                ),
                onTap: () =>
                    setDialogState(() => selectedFrequency = 'monthly'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, selectedFrequency),
              child: const Text('Enable'),
            ),
          ],
        ),
      ),
    );
    if (result != null) {
      await AutoBackupService.enable(result);
      if (mounted) setState(() {});
    }
  }

  Future<void> _showFrequencyDialog(
    BuildContext context,
    String currentFrequency,
  ) async {
    String selectedFrequency = currentFrequency;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Backup Frequency'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('Daily'),
                leading: Radio<String>(
                  value: 'daily',
                  groupValue: selectedFrequency,
                  onChanged: (v) =>
                      setDialogState(() => selectedFrequency = v!),
                ),
                onTap: () => setDialogState(() => selectedFrequency = 'daily'),
              ),
              ListTile(
                title: const Text('Weekly'),
                leading: Radio<String>(
                  value: 'weekly',
                  groupValue: selectedFrequency,
                  onChanged: (v) =>
                      setDialogState(() => selectedFrequency = v!),
                ),
                onTap: () => setDialogState(() => selectedFrequency = 'weekly'),
              ),
              ListTile(
                title: const Text('Monthly'),
                leading: Radio<String>(
                  value: 'monthly',
                  groupValue: selectedFrequency,
                  onChanged: (v) =>
                      setDialogState(() => selectedFrequency = v!),
                ),
                onTap: () =>
                    setDialogState(() => selectedFrequency = 'monthly'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, selectedFrequency),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (result != null && result != currentFrequency) {
      await AutoBackupService.enable(result);
      if (mounted) setState(() {});
    }
  }

  Widget _buildDataSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Data',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        ListTile(
          leading: _isImporting
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.file_upload),
          title: const Text('Import from CSV'),
          subtitle: const Text('Import transactions from a CSV file'),
          trailing: const Icon(Icons.chevron_right),
          onTap: _isImporting ? null : () => _performImport(context),
        ),
        ListTile(
          leading: const Icon(Icons.file_download),
          title: const Text('Export Data'),
          subtitle: const Text('Export transactions to CSV or PDF'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              builder: (context) => const ExportDialog(),
            );
          },
        ),
      ],
    );
  }

  Future<void> _performImport(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );
      if (result == null || result.files.isEmpty) return;
      final filePath = result.files.first.path;
      if (filePath == null) return;
      if (!mounted) return;

      setState(() => _isImporting = true);

      final importService = CsvImportService();
      final importResult = await importService.importFromCsv(filePath);

      if (!mounted) return;
      setState(() => _isImporting = false);

      await _showImportResultDialog(context, importResult);
    } catch (e) {
      if (mounted) {
        setState(() => _isImporting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('CSV restore failed. Please check file format.\n$e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  Future<void> _showImportResultDialog(
    BuildContext context,
    CsvImportResult result,
  ) async {
    final hasNewItems =
        result.hasNewCategories ||
        result.hasNewAccounts ||
        result.hasNewPaymentTypes ||
        result.hasNewEvents ||
        result.hasNewPlaces;

    final message = StringBuffer();
    message.writeln('${result.imported} transactions imported.');
    if (result.duplicates > 0) {
      message.writeln('${result.duplicates} duplicates skipped.');
    }
    if (result.skipped > 0) {
      message.writeln('${result.skipped} rows skipped.');
    }
    if (result.errors > 0) {
      message.writeln('${result.errors} errors.');
    }
    if (hasNewItems) {
      message.writeln();
      if (result.createdCategories.isNotEmpty) {
        message.writeln(
          'New categories: ${result.createdCategories.join(", ")}',
        );
      }
      if (result.createdAccounts.isNotEmpty) {
        message.writeln('New accounts: ${result.createdAccounts.join(", ")}');
      }
      if (result.createdPaymentTypes.isNotEmpty) {
        message.writeln(
          'New payment types: ${result.createdPaymentTypes.join(", ")}',
        );
      }
      if (result.createdEvents.isNotEmpty) {
        message.writeln(
          'New events: ${result.createdEvents.join(", ")}',
        );
      }
      if (result.createdPlaces.isNotEmpty) {
        message.writeln(
          'New places: ${result.createdPlaces.join(", ")}',
        );
      }
    }

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          result.hasErrors
              ? 'Import Completed with Errors'
              : 'CSV Restore Complete',
        ),
        content: SingleChildScrollView(child: Text(message.toString())),
        actions: [
          if (result.errorMessages.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showErrorDetails(context, result.errorMessages);
              },
              child: const Text('View Errors'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showErrorDetails(BuildContext context, List<String> errors) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import Errors'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: errors.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  errors[index],
                  style: const TextStyle(fontSize: 12),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildManageSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Manage',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        Consumer<CurrencyProvider>(
          builder: (context, currencyProvider, child) {
            final base = currencyProvider.baseCurrency;
            final subtitle = base != null
                ? 'Current: ${base.name} (${base.isoCode})'
                : 'Set app-wide display currency';
            return ListTile(
              leading: const Icon(Icons.currency_exchange),
              title: const Text('Currency'),
              subtitle: Text(subtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CurrencyScreen(),
                  ),
                );
                if (context.mounted) {
                  currencyProvider.loadCurrencies();
                }
              },
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.payment),
          title: const Text('Payment Types'),
          subtitle: const Text(
            'Manage payment methods (Cash, Card, UPI, etc.)',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PaymentTypesScreen(),
              ),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.account_balance_wallet),
          title: const Text('Budgets'),
          subtitle: const Text('Set monthly budgets per category'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const BudgetsScreen()),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.repeat),
          title: const Text('Recurring Transactions'),
          subtitle: const Text('Auto-create transactions at intervals'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const RecurringTransactionsScreen(),
              ),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.location_on),
          title: const Text('Places'),
          subtitle: const Text('Manage locations linked to transactions'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const PlacesScreen()),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.event_note),
          title: const Text('Events'),
          subtitle: const Text('Manage events to group transactions'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const EventsListScreen()),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.description),
          title: const Text('Models'),
          subtitle: const Text('Manage transaction templates'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ModelsListScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPrivacySecuritySection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Privacy & Security',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.privacy_tip_outlined),
          title: const Text('Privacy Policy'),
          subtitle: const Text('Data collection, storage, and user rights'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PrivacyPolicyScreen(),
              ),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.gavel_outlined),
          title: const Text('Terms of Service'),
          subtitle: const Text('User agreement and usage rules'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const TermsOfServiceScreen(),
              ),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.verified_user_outlined),
          title: const Text('GDPR / CCPA Compliance'),
          subtitle: const Text('Your rights under privacy regulations'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const GdprCcpaComplianceScreen(),
              ),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.admin_panel_settings_outlined),
          title: const Text('Permissions'),
          subtitle: const Text('Manage app permissions'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const PermissionManagerScreen(),
              ),
            );
          },
        ),
        ListTile(
          leading: const Icon(Icons.play_circle_outline),
          title: const Text('Startup Guide'),
          subtitle: const Text('Revisit the onboarding guide'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            await InitialSetupService.resetSetup();
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => const StartupGuideScreen(),
                ),
              );
            }
          },
        ),
        ListTile(
          leading: const Icon(Icons.support_agent_outlined),
          title: const Text('Support Developer'),
          subtitle: const Text('Contact, FAQ, and support options'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const SupportScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildInfrastructureSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Infrastructure',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.dns),
          title: const Text('Infrastructure Details'),
          subtitle: const Text(
            'Database, storage, encryption, and network info',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const InfrastructureScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAboutSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'About',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        const ListTile(
          leading: Icon(Icons.info_outline),
          title: Text('Version'),
          subtitle: Text('1.0.0'),
        ),
        const ListTile(
          leading: Icon(Icons.description_outlined),
          title: Text('Description'),
          subtitle: Text(
            'A lightweight offline-friendly personal expense tracker app.',
          ),
        ),
        ListTile(
          leading: const Icon(Icons.code),
          title: const Text('Built with'),
          subtitle: const Text('Flutter and SQLite'),
          onTap: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('About Expense Tracker'),
                content: const Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Expense Tracker v1.0.0'),
                    SizedBox(height: 8),
                    Text(
                      'A lightweight, offline-friendly personal expense tracker built with Flutter.',
                    ),
                    SizedBox(height: 16),
                    Text('Features:'),
                    Text('- Track expenses and income'),
                    Text('- Transfer between accounts'),
                    Text('- Manage accounts and categories'),
                    Text('- Multiple payment methods'),
                    Text('- Backup and restore'),
                    Text('- Dark/Light theme support'),
                    Text('- Offline-first design'),
                    Text('- GDPR and CCPA compliant'),
                    SizedBox(height: 16),
                    Text('All data is stored locally on your device.'),
                    SizedBox(height: 8),
                    Text(
                      'Trademarks: Expense Tracker name and logo are trademarks.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ],
              ),
            );
          },
        ),
        const ListTile(
          leading: Icon(Icons.copyright),
          title: Text('Trademark Notice'),
          subtitle: Text(
            'Expense Tracker name, logo, and related marks are trademarks. '
            'All other trademarks belong to their respective owners.',
          ),
        ),
      ],
    );
  }

  String _getThemeModeText(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light theme';
      case ThemeMode.dark:
        return 'Dark theme';
      case ThemeMode.system:
        return 'System default';
    }
  }

  String _getFrequencyText(String frequency) {
    switch (frequency) {
      case 'daily':
        return 'Every day';
      case 'weekly':
        return 'Every week';
      case 'monthly':
        return 'Every month';
      default:
        return 'Every week';
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}






