import 'package:flutter/material.dart';

/// Developer Support screen with FAQ, support options, and GitHub Issues link.
class SupportScreen extends StatelessWidget {
  const SupportScreen({super.key});

  static const String githubRepo = 'github.com/steevannlasrado-oss/expense-tracker-app';
  static const String githubIssues = '$githubRepo/issues';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Support Developer')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(
                      Icons.favorite,
                      size: 40,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Thank you for using Expense Tracker!',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimaryContainer,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Your support helps keep this app free and ad-free.',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // GitHub Issues Section
            Text(
              'Get Help',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.bug_report_outlined),
                    title: const Text('Report a Bug'),
                    subtitle: const Text(
                      'Found a bug? Report it on GitHub Issues.',
                    ),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Report a Bug'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('To report a bug, please visit:'),
                              const SizedBox(height: 8),
                              Text(
                                githubIssues,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 16),
                              const Text('Please include:'),
                              const Text('• What you were doing'),
                              const Text('• What happened'),
                              const Text('• What you expected to happen'),
                              const Text('• Your device and OS version'),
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
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.code),
                    title: const Text('GitHub Repository'),
                    subtitle: Text(githubRepo),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('GitHub: $githubRepo'),
                          duration: const Duration(seconds: 4),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // FAQ Section
            Text(
              'Frequently Asked Questions',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  _buildFAQItem(
                    context,
                    'How do I create a backup?',
                    'Go to Settings → Backup Now. The backup will be saved as a ZIP file in your chosen location.',
                  ),
                  const Divider(height: 1),
                  _buildFAQItem(
                    context,
                    'How do I restore from a backup?',
                    'Go to Settings → Restore and select your backup file. All data will be replaced with the backup contents.',
                  ),
                  const Divider(height: 1),
                  _buildFAQItem(
                    context,
                    'Is my data safe?',
                    'Yes! All data is stored locally on your device. No data is sent to external servers.',
                  ),
                  const Divider(height: 1),
                  _buildFAQItem(
                    context,
                    'How do I use Models (templates)?',
                    'Create models in Settings → Models. Then in Add Transaction, tap the icon next to the Title field to select a template.',
                  ),
                  const Divider(height: 1),
                  _buildFAQItem(
                    context,
                    'Can I export my data?',
                    'Yes! Use the Export feature to export transactions to CSV or PDF format.',
                  ),
                  const Divider(height: 1),
                  _buildFAQItem(
                    context,
                    'How do I delete all data?',
                    'Go to Settings → Advanced → Clear All Data. This action cannot be undone.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Rate and Share Section
            Text(
              'Support the App',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.star_outline),
                    title: const Text('Rate the App'),
                    subtitle: const Text(
                      'Leave a review (available after app store release)',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    enabled: false,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Coming soon! Rate us on the app store after release.',
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.share_outlined),
                    title: const Text('Share with Friends'),
                    subtitle: const Text(
                      'Help spread the word about Expense Tracker',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Check out Expense Tracker - a lightweight offline expense tracker!',
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQItem(BuildContext context, String question, String answer) {
    return ExpansionTile(
      title: Text(
        question,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Text(
            answer,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        ),
      ],
    );
  }
}