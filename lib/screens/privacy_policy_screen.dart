import 'package:flutter/material.dart';

/// Privacy Policy screen explaining data collection, storage, user rights,
/// GDPR/CCPA compliance, and security measures.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy Policy')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            _buildSection(
              context,
              'Data Collection',
              Icons.data_usage,
              'This app collects and stores the following data locally on your device:\n\n'
                  '- Accounts (e.g., Wallet, Bank, Cash)\n'
                  '- Categories (Income, Expense with subcategories)\n'
                  '- Payment Types (Cash, Card, UPI, etc.)\n'
                  '- Transactions (title, amount, date, notes)\n'
                  '- Attachments (images linked to transactions)\n'
                  '- Events (to group transactions)\n'
                  '- Budgets and recurring transaction templates\n\n'
                  'All data is stored locally on your device. No data is transmitted to external servers.',
            ),
            _buildSection(
              context,
              'Data Storage',
              Icons.storage,
              'All data is stored in a local SQLite database on your device. '
                  'Optional encrypted backups can be created and stored in your chosen location. '
                  'The app does not use cloud synchronization unless explicitly configured by you.\n\n'
                  '- Database: SQLite (local device storage)\n'
                  '- Backups: Encrypted ZIP files (optional)\n'
                  '- Attachments: Device file system\n'
                  '- Preferences: SharedPreferences (local)',
            ),
            _buildSection(
              context,
              'Security Measures',
              Icons.security,
              'The app implements the following security measures:\n\n'
                  '- SQL Injection Prevention: All database queries use parameterized statements\n'
                  '- Input Sanitization: User input is validated before processing\n'
                  '- Encrypted Backups: Backup files are encrypted with AES-256\n'
                  '- No Network Transmission: All data stays on your device\n'
                  '- OWASP Top 10 Compliance: Code follows secure development practices\n'
                  '- No Sensitive Data in Logs: API keys and secrets are never logged',
            ),
            _buildSection(
              context,
              'OWASP Top 10 (2026) Compliance',
              Icons.shield,
              'This app addresses key OWASP security concerns:\n\n'
                  '1. Injection: Parameterized SQL queries prevent injection attacks\n'
                  '2. Broken Access Control: Local-only data with no remote access\n'
                  '3. Cryptographic Failures: AES-256 encryption for backups\n'
                  '4. Insecure Design: Minimal attack surface (offline-first)\n'
                  '5. Security Misconfiguration: No exposed debug endpoints\n'
                  '6. Vulnerable Components: Regular dependency updates\n'
                  '7. Auth Failures: No authentication required (local app)\n'
                  '8. Data Integrity: Checksums on backup files\n'
                  '9. Logging Failures: No sensitive data in logs\n'
                  '10. SSRF: No server-side requests (offline app)',
            ),
            _buildSection(
              context,
              'GDPR Compliance (EU Users)',
              Icons.policy,
              'Under the General Data Protection Regulation (GDPR), you have the right to:\n\n'
                  '- Access: View all data stored in the app at any time\n'
                  '- Rectification: Edit or correct any data directly in the app\n'
                  '- Erasure: Delete any data or clear all data from Settings\n'
                  '- Portability: Export all data to CSV or PDF format\n'
                  '- Restrict Processing: Disable features you do not wish to use\n'
                  '- Object: Stop using the app and delete all data at any time\n'
                  '- Withdraw Consent: Revoke any app permissions\n\n'
                  'Our lawful basis for processing: Legitimate interest (providing the service you requested). '
                  'Since all data is stored locally, we act as both data controller and processor.',
            ),
            _buildSection(
              context,
              'CCPA Compliance (California Users)',
              Icons.gavel,
              'Under the California Consumer Privacy Act (CCPA), you have the right to:\n\n'
                  '- Know: See what personal information is collected and how it is used\n'
                  '- Delete: Request deletion of your personal information\n'
                  '- Opt-Out: Opt out of the sale of personal information (not applicable - we do not sell data)\n'
                  '- Non-Discrimination: Receive equal service regardless of privacy choices\n'
                  '- Correct: Correct inaccurate personal information\n'
                  '- Limit: Limit use of sensitive personal information\n\n'
                  'We do not sell, share, or disclose your personal information to third parties.',
            ),
            _buildSection(
              context,
              'Data Retention',
              Icons.schedule,
              'Since all data is stored locally on your device:\n\n'
                  '- Data exists only as long as you keep it on your device\n'
                  '- Uninstalling the app removes the local database and all stored data\n'
                  '- Backup files are stored in your chosen location and are your responsibility\n'
                  '- We have no ability to access, modify, or delete your data remotely\n'
                  '- There is no server-side data retention because there is no server',
            ),
            _buildSection(
              context,
              'Cookies and Tracking',
              Icons.cookie,
              'This app does not use cookies, web beacons, pixel tags, or any other '
                  'tracking technologies. The app is fully offline and does not '
                  'communicate with any external servers.\n\n'
                  'No analytics, advertising, or tracking SDKs are included in the app.',
            ),
            _buildSection(
              context,
              'Children\'s Privacy',
              Icons.child_care,
              'This app is not directed at children under 13 years of age. '
                  'We do not knowingly collect personal information from children.\n\n'
                  'If you believe a child has provided personal information through '
                  'the app, please contact us immediately.',
            ),
            _buildSection(
              context,
              'User Rights',
              Icons.person,
              'You have full control over your data:\n\n'
                  '- View Data: Access all stored data through the app\n'
                  '- Export Data: Export transactions to CSV or PDF\n'
                  '- Delete Data: Delete individual items or clear all data\n'
                  '- Backup Data: Create encrypted backups at any time\n'
                  '- Restore Data: Restore from any backup file\n'
                  '- No Lock-in: All data can be exported in standard formats',
            ),
            _buildSection(
              context,
              'Permissions',
              Icons.admin_panel_settings,
              'The app requests the following permissions:\n\n'
                  '- Camera: To capture receipt/attachment images\n'
                  '- Storage: To save and read backup files\n'
                  '- Gallery: To select images for attachments\n\n'
                  'All permissions are optional and can be managed in Settings then Permissions.',
            ),
            _buildSection(
              context,
              'Trademark Notice',
              Icons.copyright,
              'Expense Tracker, its logo, and all related names, logos, product '
                  'and service names are trademarks. You may not use these marks '
                  'without written permission.\n\n'
                  'Third-party libraries used in the app are subject to their '
                  'respective open-source licenses.',
            ),
            _buildSection(
              context,
              'Changes to This Policy',
              Icons.update,
              'We may update this Privacy Policy from time to time. Changes will '
                  'be effective immediately upon posting within the app.\n\n'
                  'Your continued use of the app after changes constitutes acceptance '
                  'of the updated policy. We encourage you to review this policy periodically.\n\n'
                  'Last updated: 2025\n'
                  'Version: 1.0.0',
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
              Icons.info_outline,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'This app is offline-first. Your data never leaves your device unless you explicitly export or back it up.',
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
          Text(
            content,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}
