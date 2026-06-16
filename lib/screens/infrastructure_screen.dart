import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

/// Infrastructure screen showing database, storage, encryption,
/// and network configuration details.
class InfrastructureScreen extends StatefulWidget {
  const InfrastructureScreen({super.key});

  @override
  State<InfrastructureScreen> createState() => _InfrastructureScreenState();
}

class _InfrastructureScreenState extends State<InfrastructureScreen> {
  String _dbPath = 'Loading...';
  String _attachmentsPath = 'Loading...';
  String _backupPath = 'Loading...';
  String _dbSize = 'Loading...';

  @override
  void initState() {
    super.initState();
    _loadPaths();
  }

  Future<void> _loadPaths() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final dbFile = File('${appDir.path}/expense_tracker.db');
      String dbSizeStr = 'Not found';
      if (await dbFile.exists()) {
        final bytes = await dbFile.length();
        if (bytes < 1024) {
          dbSizeStr = '$bytes B';
        } else if (bytes < 1024 * 1024) {
          dbSizeStr = '${(bytes / 1024).toStringAsFixed(1)} KB';
        } else {
          dbSizeStr = '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
        }
      }
      if (mounted) {
        setState(() {
          _dbPath = '${appDir.path}/expense_tracker.db';
          _attachmentsPath = '${appDir.path}/attachments/';
          _backupPath = '${appDir.path}/backups/';
          _dbSize = dbSizeStr;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _dbPath = 'Error: $e';
          _attachmentsPath = 'Error: $e';
          _backupPath = 'Error: $e';
          _dbSize = 'Error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Infrastructure')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            _buildSection(
              context,
              'Database',
              Icons.storage,
              'Type: SQLite\n'
                  'Version: 9\n'
                  'Path: $_dbPath\n'
                  'Size: $_dbSize\n'
                  'Mode: Local-only (no cloud sync)\n'
                  'Foreign Keys: Enabled\n'
                  'WAL Mode: Enabled for performance',
            ),
            _buildSection(
              context,
              'Storage',
              Icons.folder,
              'Attachments Path: $_attachmentsPath\n'
                  'Backup Path: $_backupPath\n'
                  'Format: ZIP (JSON + SQLite + Attachments)\n'
                  'Max Backups: 5 (configurable)\n'
                  'Auto-Backup: Daily/Weekly/Monthly (optional)',
            ),
            _buildSection(
              context,
              'Encryption',
              Icons.lock,
              'Backup Format: ZIP (no encryption yet)\n'
                  'Database: Device-level (OS managed)\n'
                  'Attachments: Device-level (OS managed)\n'
                  'No data transmitted over network\n'
                  'No external API calls',
            ),
            _buildSection(
              context,
              'Network',
              Icons.wifi_off,
              'Mode: Offline-first (100% offline)\n'
                  'Internet Permission: Not required\n'
                  'API Calls: None\n'
                  'Analytics: None\n'
                  'Crash Reporting: None (local only)\n'
                  'Third-Party SDKs: None for tracking',
            ),
            _buildSection(
              context,
              'Security',
              Icons.security,
              'SQL Injection Prevention: Parameterized queries\n'
                  'Input Validation: All user inputs sanitized\n'
                  'XSS Prevention: Not applicable (no web views)\n'
                  'CSRF Prevention: Not applicable (no server)\n'
                  'OWASP Top 10: Addressed for offline apps\n'
                  'Code Obfuscation: Enabled in release builds',
            ),
            _buildSection(
              context,
              'Platform',
              Icons.phone_android,
              'Framework: Flutter\n'
                  'Language: Dart\n'
                  'Database: SQLite via sqflite\n'
                  'State Management: Provider\n'
                  'Min SDK: Android 8.0 (API 26)\n'
                  'Target SDK: Android 14 (API 34)\n'
                  'Architecture: ARM64, x86_64',
            ),
            _buildSection(
              context,
              'Data Portability',
              Icons.import_export,
              'Export Formats: CSV, PDF\n'
                  'Backup Format: ZIP (JSON + SQLite + files)\n'
                  'Import: From backup ZIP or JSON files\n'
                  'No vendor lock-in: Standard formats\n'
                  'Full data deletion available\n'
                  'GDPR Article 20 compliant (data portability)',
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.dns,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'This app runs entirely on your device. No data is sent to any server.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    String title,
    IconData icon,
    String content,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 24,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              content,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                height: 1.5,
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }
}