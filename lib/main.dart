import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/account_provider.dart';
import 'providers/budget_provider.dart';
import 'providers/category_provider.dart';
import 'providers/chart_provider.dart';
import 'providers/currency_provider.dart';
import 'providers/event_provider.dart';
import 'providers/model_provider.dart';
import 'providers/payment_type_provider.dart';
import 'providers/place_provider.dart';
import 'providers/recurring_transaction_provider.dart';
import 'providers/transaction_provider.dart';
import 'providers/theme_provider.dart';
import 'services/auto_backup_service.dart';
import 'services/initial_setup_service.dart';
import 'services/error_handler.dart';
import 'services/scheduled_export_service.dart';
import 'screens/home_screen.dart';
import 'screens/startup_guide_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ErrorHandler.setupGlobalHandlers();
  await ErrorHandler.initialize();

  final themeProvider = ThemeProvider();
  await themeProvider.initializeTheme();

  await InitialSetupService.initialize();

  try {
    await AutoBackupService.executeBackupIfNeeded();
  } catch (e, stack) {
    await ErrorHandler.logError('AutoBackup', e, stack);
  }

  try {
    await ScheduledExportService.executeExportIfNeeded();
  } catch (e, stack) {
    await ErrorHandler.logError('ScheduledExport', e, stack);
  }

  // Create provider instances ONCE — used for both seeding and app
  final currencyProvider = CurrencyProvider();
  await currencyProvider.loadCurrencies();

  final accountProvider = AccountProvider();
  final categoryProvider = CategoryProvider();
  final paymentTypeProvider = PaymentTypeProvider();
  final recurringTransactionProvider = RecurringTransactionProvider();
  final transactionProvider = TransactionProvider();

  // Seed default data on first launch
  await accountProvider.seedDefaultAccounts();
  await categoryProvider.seedDefaultCategories();
  await paymentTypeProvider.seedDefaultPaymentTypes();

  // Generate due recurring transactions at startup
  try {
    await recurringTransactionProvider.loadRecurringTransactions();
    final generated = await recurringTransactionProvider.generateDueTransactions(
      addTransaction: (tx) => transactionProvider.addTransaction(tx),
    );
    if (generated > 0) {
      debugPrint('[Startup] Generated $generated recurring transaction(s)');
    }
  } catch (e, stack) {
    await ErrorHandler.logError('RecurringTxStartup', e, stack);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => themeProvider),
        ChangeNotifierProvider(create: (_) => accountProvider),
        ChangeNotifierProvider(create: (_) => categoryProvider),
        ChangeNotifierProvider(create: (_) => paymentTypeProvider),
        ChangeNotifierProvider(create: (_) => transactionProvider),
        ChangeNotifierProvider(create: (_) => BudgetProvider()),
        ChangeNotifierProvider(create: (_) => recurringTransactionProvider),
        ChangeNotifierProvider(create: (_) => PlaceProvider()),
        ChangeNotifierProvider(create: (_) => currencyProvider),
        ChangeNotifierProvider(create: (_) => EventProvider()),
        ChangeNotifierProvider(create: (_) => ModelProvider()),
        ChangeNotifierProvider(create: (_) => ChartProvider()),
      ],
      child: const ExpenseTrackerApp(),
    ),
  );
}

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final bool showGuide = InitialSetupService.isFirstLaunch();

        return MaterialApp(
          title: 'Expense Tracker',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.teal,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.teal,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          themeMode: themeProvider.themeMode,
          home: showGuide ? const StartupGuideScreen() : const HomeScreen(),
        );
      },
    );
  }
}