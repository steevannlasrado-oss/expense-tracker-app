// ignore_for_file: deprecated_member_use, prefer_const_constructors
import 'package:flutter/material.dart';
import '../services/initial_setup_service.dart';
import '../services/permission_service.dart';
import 'home_screen.dart';

/// Onboarding flow shown on first launch.
class StartupGuideScreen extends StatefulWidget {
  const StartupGuideScreen({super.key});

  @override
  State<StartupGuideScreen> createState() => _StartupGuideScreenState();
}

class _StartupGuideScreenState extends State<StartupGuideScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Setup selections
  String _selectedCurrency = 'INR';
  bool _autoBackup = false;
  bool _notifications = false;

  final int _totalPages = 6;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _fadeController, curve: Curves.easeIn));
    _fadeController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _skip() {
    _completeSetup();
  }

  /// Complete the startup setup with error handling and INR fallback.
  /// Saves currency to BOTH SharedPreferences and SQLite currency_table.
  /// If saving fails, shows snackbar and defaults to INR.
  Future<void> _completeSetup() async {
    // Validate currency selection
    if (!InitialSetupService.supportedCurrencies.contains(_selectedCurrency)) {
      _selectedCurrency = 'INR';
    }

    // Save currency with error handling
    bool currencySaved = false;
    try {
      currencySaved = await InitialSetupService.setBaseCurrency(
        _selectedCurrency,
      );
    } catch (e) {
      debugPrint('[StartupGuide] Currency save error: $e');
    }

    if (!currencySaved) {
      // Fallback to INR
      _selectedCurrency = 'INR';
      try {
        await InitialSetupService.setBaseCurrency('INR');
      } catch (e) {
        debugPrint('[StartupGuide] Fallback INR save error: $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Currency setup failed. Defaulting to INR.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }

    // Save other preferences
    try {
      await InitialSetupService.setAutoBackup(_autoBackup);
      await InitialSetupService.setNotifications(_notifications);
      await InitialSetupService.completeSetup();
    } catch (e) {
      debugPrint('[StartupGuide] Other preferences save error: $e');
    }

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: TextButton(onPressed: _skip, child: const Text('Skip')),
              ),
            ),
            // Page content
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (page) {
                  setState(() => _currentPage = page);
                },
                children: [
                  _buildWelcomePage(),
                  _buildPurposePage(),
                  _buildModulesPage(),
                  _buildCurrencyPage(),
                  _buildPermissionsPage(),
                  _buildCompletePage(),
                ],
              ),
            ),
            // Bottom navigation
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Page indicators
          Row(
            children: List.generate(_totalPages, (index) {
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: _currentPage == index ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _currentPage == index
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(
                          context,
                        ).colorScheme.outline.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
          const Spacer(),
          // Next / Get Started button
          FilledButton(
            onPressed: _currentPage == _totalPages - 1
                ? _completeSetup
                : _nextPage,
            child: Text(
              _currentPage == _totalPages - 1 ? 'Get Started' : 'Next',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomePage() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.account_balance_wallet,
              size: 100,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 32),
            Text(
              'Welcome to Expense Tracker',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'Your lightweight, offline-friendly personal expense tracker.',
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPurposePage() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.offline_pin,
            size: 80,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            '100% Offline',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            'All your data stays on your device. No cloud sync, no tracking, no ads. Your financial data is completely private.',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildFeatureRow(Icons.storage, 'Local SQLite database'),
                  _buildFeatureRow(Icons.backup, 'Encrypted backups'),
                  _buildFeatureRow(Icons.security, 'OWASP Top 10 compliant'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Text(text),
        ],
      ),
    );
  }

  Widget _buildModulesPage() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Key Features',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: [
                _buildModuleCard(
                  Icons.dashboard,
                  'Dashboard',
                  'Daily, weekly, and monthly summaries with charts',
                ),
                _buildModuleCard(
                  Icons.account_balance_wallet,
                  'Accounts',
                  'Manage Wallet, Bank, Cash, and more',
                ),
                _buildModuleCard(
                  Icons.swap_horiz,
                  'Transactions',
                  'Add expenses, income, and transfers',
                ),
                _buildModuleCard(
                  Icons.event_note,
                  'Events',
                  'Group transactions by events or trips',
                ),
                _buildModuleCard(
                  Icons.description,
                  'Models',
                  'Create templates for recurring transactions',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModuleCard(IconData icon, String title, String subtitle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
        subtitle: Text(subtitle),
      ),
    );
  }

  Widget _buildCurrencyPage() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.currency_exchange,
            size: 80,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'Choose Your Currency',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Select your base currency. This will be used throughout the app.',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Currency dropdown with Name + ISO + Symbol
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCurrency,
                    decoration: const InputDecoration(
                      labelText: 'Base Currency',
                      prefixIcon: Icon(Icons.monetization_on),
                      border: OutlineInputBorder(),
                    ),
                    items: InitialSetupService.supportedCurrencies.map((code) {
                      final symbol = InitialSetupService.getCurrencySymbol(
                        code,
                      );
                      final name = _getCurrencyDisplayName(code);
                      return DropdownMenuItem(
                        value: code,
                        child: Text('$name ($code) $symbol'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedCurrency = value);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Enable Auto-Backup'),
                    subtitle: const Text('Automatically backup on a schedule'),
                    value: _autoBackup,
                    onChanged: (value) => setState(() => _autoBackup = value),
                  ),
                  SwitchListTile(
                    title: const Text('Enable Notifications'),
                    subtitle: const Text(
                      'Reminders for budgets and recurring transactions',
                    ),
                    value: _notifications,
                    onChanged: (value) =>
                        setState(() => _notifications = value),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Get a short display name for a currency code.
  String _getCurrencyDisplayName(String code) {
    const names = {
      'INR': 'Indian Rupee',
      'USD': 'US Dollar',
      'EUR': 'Euro',
      'GBP': 'British Pound',
      'JPY': 'Japanese Yen',
      'AUD': 'Australian Dollar',
      'CAD': 'Canadian Dollar',
      'CHF': 'Swiss Franc',
      'CNY': 'Chinese Yuan',
      'KRW': 'S. Korean Won',
      'SGD': 'Singapore Dollar',
      'HKD': 'Hong Kong Dollar',
      'NZD': 'NZ Dollar',
      'SEK': 'Swedish Krona',
      'NOK': 'Norwegian Krone',
      'DKK': 'Danish Krone',
      'ZAR': 'S. African Rand',
      'BRL': 'Brazilian Real',
      'MXN': 'Mexican Peso',
      'RUB': 'Russian Ruble',
      'TRY': 'Turkish Lira',
      'AED': 'UAE Dirham',
      'SAR': 'Saudi Riyal',
      'THB': 'Thai Baht',
      'MYR': 'Malaysian Ringgit',
      'IDR': 'Indonesian Rupiah',
      'PHP': 'Philippine Peso',
      'VND': 'Vietnamese Dong',
      'BDT': 'Bangladeshi Taka',
      'PKR': 'Pakistani Rupee',
      'LKR': 'Sri Lankan Rupee',
      'NPR': 'Nepalese Rupee',
    };
    return names[code] ?? code;
  }

  Widget _buildPermissionsPage() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.security,
            size: 80,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 24),
          Text(
            'App Permissions',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Grant permissions for the best experience. You can change these later in Settings.',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                _buildPermissionTile(
                  Icons.folder,
                  'Storage',
                  'Save backups and attachments',
                  () async {
                    await PermissionService.requestStorage();
                    setState(() {});
                  },
                ),
                const Divider(height: 1),
                _buildPermissionTile(
                  Icons.camera_alt,
                  'Camera',
                  'Take photos of receipts',
                  () async {
                    await PermissionService.requestCamera();
                    setState(() {});
                  },
                ),
                const Divider(height: 1),
                _buildPermissionTile(
                  Icons.notifications,
                  'Notifications',
                  'Budget and transaction reminders',
                  () async {
                    await PermissionService.requestNotification();
                    setState(() {});
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onRequest,
  ) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: TextButton(onPressed: onRequest, child: const Text('Allow')),
    );
  }

  Widget _buildCompletePage() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, size: 100, color: Colors.green),
          const SizedBox(height: 32),
          Text(
            'You\'re All Set!',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Your preferences have been saved. You can always change these in Settings.',
            style: Theme.of(context).textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    'Setup Summary',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryRow(
                    'Currency',
                    '$_selectedCurrency (${InitialSetupService.getCurrencySymbol(_selectedCurrency)})',
                  ),
                  _buildSummaryRow(
                    'Auto-Backup',
                    _autoBackup ? 'Enabled' : 'Disabled',
                  ),
                  _buildSummaryRow(
                    'Notifications',
                    _notifications ? 'Enabled' : 'Disabled',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
