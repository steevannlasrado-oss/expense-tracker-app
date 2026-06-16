import 'package:flutter/material.dart';

/// GDPR/CCPA Compliance screen explaining user rights under
/// European GDPR and California CCPA privacy regulations.
class GdprCcpaComplianceScreen extends StatelessWidget {
  const GdprCcpaComplianceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('GDPR / CCPA Compliance')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            _buildSection(
              context,
              'Your Rights Under GDPR',
              Icons.policy,
              'The General Data Protection Regulation (GDPR) grants you the following rights:\n\n'
                  '- Right to Access: You can view all data stored about you in the App at any time.\n'
                  '- Right to Rectification: You can edit or correct any data directly in the App.\n'
                  '- Right to Erasure: You can delete any data item or clear all data from Settings.\n'
                  '- Right to Data Portability: You can export all your data to CSV or PDF format.\n'
                  '- Right to Restrict Processing: You can disable features you do not wish to use.\n'
                  '- Right to Object: You can stop using the App at any time and delete all data.\n'
                  '- Right to Withdraw Consent: You can revoke any permission granted to the App.',
            ),
            _buildSection(
              context,
              'Your Rights Under CCPA',
              Icons.gavel_outlined,
              'The California Consumer Privacy Act (CCPA) provides California residents with:\n\n'
                  '- Right to Know: You can see what personal information is collected and how it is used.\n'
                  '- Right to Delete: You can request deletion of your personal information.\n'
                  '- Right to Opt-Out: You can opt out of the sale of personal information (not applicable - we do not sell data).\n'
                  '- Right to Non-Discrimination: You will not receive different service for exercising your rights.\n'
                  '- Right to Correct: You can correct inaccurate personal information.\n'
                  '- Right to Limit Use: You can limit use of sensitive personal information.',
            ),
            _buildSection(
              context,
              'How This App Complies',
              Icons.verified,
              'Expense Tracker is designed with privacy by design principles:\n\n'
                  '- Local-Only Storage: All data stays on your device. We never transmit data to external servers.\n'
                  '- No Data Collection: We do not collect, track, or analyze your personal information.\n'
                  '- No Third-Party Sharing: Your data is never shared with third parties.\n'
                  '- No Advertising: The App does not use advertising or tracking SDKs.\n'
                  '- No Account Required: You do not need to create an account or provide personal information.\n'
                  '- Full Data Control: You can export or delete all data at any time.\n'
                  '- Encrypted Backups: Optional backup encryption protects your data at rest.',
            ),
            _buildSection(
              context,
              'Data We Do NOT Collect',
              Icons.block,
              'To be transparent, here is what we explicitly do NOT collect:\n\n'
                  '- No name, email, or phone number\n'
                  '- No location data (unless you manually enter places)\n'
                  '- No device identifiers or advertising IDs\n'
                  '- No usage analytics or crash reports sent to external servers\n'
                  '- No IP address or network information\n'
                  '- No contacts, photos, or files (except attachments you explicitly add)\n'
                  '- No biometric or health data\n'
                  '- No financial account numbers or credentials',
            ),
            _buildSection(
              context,
              'Data Retention',
              Icons.schedule,
              'Since all data is stored locally on your device:\n\n'
                  '- Data exists only as long as you keep it on your device.\n'
                  '- Uninstalling the App removes the local database and all stored data.\n'
                  '- Backup files you create are stored in your chosen location and are your responsibility.\n'
                  '- We have no ability to access, modify, or delete your data remotely.\n'
                  '- There is no server-side data retention because there is no server.',
            ),
            _buildSection(
              context,
              'Cookies and Tracking',
              Icons.cookie_outlined,
              'This App does not use cookies, web beacons, pixel tags, or any other '
                  'tracking technologies. The App is fully offline and does not '
                  'communicate with any external servers.\n\n'
                  'If the App includes any web-based features in the future, '
                  'cookie consent will be obtained before any tracking occurs.',
            ),
            _buildSection(
              context,
              'Children\'s Privacy',
              Icons.child_care,
              'This App is not directed at children under 13 years of age. '
                  'We do not knowingly collect personal information from children.\n\n'
                  'If you believe a child has provided personal information through '
                  'the App, please contact us immediately and we will assist in '
                  'removing the data.',
            ),
            _buildSection(
              context,
              'Data Breach Notification',
              Icons.security,
              'Since all data is stored locally on your device:\n\n'
                  '- A "data breach" in the traditional sense is not possible because '
                  'we do not store your data on any server.\n'
                  '- Your data security depends on your device security (screen lock, '
                  'encryption, OS updates).\n'
                  '- We recommend using device-level encryption and strong passwords.\n'
                  '- If you suspect your device has been compromised, change your '
                  'passwords and restore from a clean backup.',
            ),
            _buildSection(
              context,
              'International Data Transfers',
              Icons.public,
              'Since this App operates entirely offline:\n\n'
                  '- Your data never leaves your device unless you explicitly export or back it up.\n'
                  '- There are no international data transfers.\n'
                  '- No data is stored in any cloud service or foreign jurisdiction.\n'
                  '- You have complete physical control over where your data resides.',
            ),
            _buildSection(
              context,
              'Contact and Complaints',
              Icons.contact_support,
              'If you have any questions about your privacy rights or how this App '
                  'handles your data:\n\n'
                  '- Use the Support section in App Settings to contact us.\n'
                  '- You also have the right to lodge a complaint with your local '
                  'Data Protection Authority (DPA) or the California Attorney General.\n\n'
                  'We are committed to resolving any concerns promptly and transparently.\n\n'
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
                'This App is designed to comply with GDPR and CCPA. '
                'All data stays on your device - we never collect or transmit your information.',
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
