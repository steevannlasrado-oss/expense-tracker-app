import 'package:flutter/material.dart';

/// Terms of Service screen outlining user agreement, app usage rules,
/// intellectual property, liability, and governing law.
class TermsOfServiceScreen extends StatelessWidget {
  const TermsOfServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Terms of Service')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            _buildSection(
              context,
              'Agreement to Terms',
              Icons.gavel,
              'By downloading, installing, or using Expense Tracker ("the App"), '
                  'you agree to be bound by these Terms of Service. If you do not '
                  'agree to these terms, do not use the App.\n\n'
                  'These terms constitute a legally binding agreement between you '
                  'and the App developer ("we", "us", "our").',
            ),
            _buildSection(
              context,
              'License Grant',
              Icons.verified_user,
              'We grant you a limited, non-exclusive, non-transferable, revocable '
                  'license to use the App for personal, non-commercial purposes.\n\n'
                  '- You may install and use the App on devices you own or control.\n'
                  '- You may not copy, modify, distribute, sell, or lease any part of the App.\n'
                  '- You may not reverse engineer, decompile, or disassemble the App.\n'
                  '- You may not remove or alter any proprietary notices or labels.',
            ),
            _buildSection(
              context,
              'User Responsibilities',
              Icons.person_outline,
              'You are responsible for:\n\n'
                  '- All data you enter into the App (transactions, accounts, categories, etc.)\n'
                  '- Maintaining the security of your device and data\n'
                  '- Ensuring your use of the App complies with applicable laws\n'
                  '- Creating and maintaining backups of your data\n'
                  '- Any consequences of sharing your device or backup files with others',
            ),
            _buildSection(
              context,
              'Data Ownership and Responsibility',
              Icons.folder_shared,
              'You own all data you enter into the App. We do not access, collect, '
                  'or transmit your data to any server. All data is stored locally '
                  'on your device.\n\n'
                  'We are not responsible for:\n'
                  '- Data loss due to device failure, theft, or damage\n'
                  '- Data loss due to uninstalling the App without backup\n'
                  '- Unauthorized access to your device or data\n'
                  '- Accuracy of financial calculations or reports you generate',
            ),
            _buildSection(
              context,
              'Intellectual Property',
              Icons.copyright,
              'The App, including its code, design, graphics, logos, and documentation, '
                  'is protected by copyright, trademark, and other intellectual property laws.\n\n'
                  'Expense Tracker name, logo, and related marks are trademarks. '
                  'You may not use our trademarks without written permission.\n\n'
                  'Third-party libraries used in the App are subject to their respective '
                  'open-source licenses (see Open Source Licenses in About section).',
            ),
            _buildSection(
              context,
              'Disclaimer of Warranties',
              Icons.warning_amber,
              'THE APP IS PROVIDED "AS IS" AND "AS AVAILABLE" WITHOUT WARRANTIES OF ANY KIND, '
                  'EITHER EXPRESS OR IMPLIED.\n\n'
                  'We do not warrant that:\n'
                  '- The App will be error-free or uninterrupted\n'
                  '- All defects will be corrected\n'
                  '- The App will meet your specific requirements\n'
                  '- The App will be compatible with all devices or operating system versions',
            ),
            _buildSection(
              context,
              'Limitation of Liability',
              Icons.shield_outlined,
              'TO THE MAXIMUM EXTENT PERMITTED BY LAW, WE SHALL NOT BE LIABLE FOR:\n\n'
                  '- Any indirect, incidental, special, or consequential damages\n'
                  '- Loss of data, profits, or business opportunities\n'
                  '- Damages arising from your use or inability to use the App\n'
                  '- Damages arising from unauthorized access to your data\n'
                  '- Damages arising from any third-party content or services',
            ),
            _buildSection(
              context,
              'Indemnification',
              Icons.handshake,
              'You agree to indemnify and hold us harmless from any claims, damages, '
                  'losses, or expenses arising from:\n\n'
                  '- Your use of the App\n'
                  '- Your violation of these Terms\n'
                  '- Your violation of any third-party rights\n'
                  '- Any data you enter into the App',
            ),
            _buildSection(
              context,
              'Modifications to Terms',
              Icons.update,
              'We reserve the right to modify these Terms of Service at any time. '
                  'Changes will be effective immediately upon posting within the App.\n\n'
                  'Your continued use of the App after changes constitutes acceptance '
                  'of the new Terms. We encourage you to review these Terms periodically.',
            ),
            _buildSection(
              context,
              'Termination',
              Icons.exit_to_app,
              'These Terms remain in effect until terminated by either party.\n\n'
                  'You may terminate by uninstalling the App from all your devices.\n'
                  'We may terminate or suspend your access at any time for any reason.\n\n'
                  'Upon termination, your right to use the App ceases immediately. '
                  'Provisions regarding data ownership, liability, and indemnification '
                  'survive termination.',
            ),
            _buildSection(
              context,
              'Governing Law',
              Icons.public,
              'These Terms shall be governed by and construed in accordance with '
                  'applicable local laws, without regard to conflict of law principles.\n\n'
                  'Any disputes arising from these Terms or your use of the App '
                  'shall be resolved through good-faith negotiation first, then '
                  'through binding arbitration if necessary.',
            ),
            _buildSection(
              context,
              'Trademark Notice',
              Icons.copyright,
              'Expense Tracker, its logo, and all related names, logos, product '
                  'and service names, designs, and slogans are trademarks of the '
                  'App developer. You may not use such marks without prior written '
                  'permission.\n\n'
                  'All other trademarks, registered trademarks, product names, and '
                  'company names mentioned in the App are the property of their '
                  'respective owners. Mention of third-party products or services '
                  'is for informational purposes only and does not constitute '
                  'endorsement or recommendation.',
            ),
            _buildSection(
              context,
              'Contact',
              Icons.email_outlined,
              'For questions about these Terms of Service, please contact us through '
                  'the Support section in the App Settings.\n\n'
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
                'These Terms of Service govern your use of Expense Tracker. '
                'Please read them carefully.',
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
