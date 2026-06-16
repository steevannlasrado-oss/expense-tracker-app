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

  final currencyProvider = CurrencyProvider();
  await currencyProvider.loadCurrencies();

  // Seed default data on first launch
  final accountProvider = AccountProvider();
  final categoryProvider = CategoryProvider();
  final paymentTypeProvider = PaymentTypeProvider();
  await accountProvider.seedDefaultAccounts();
  await categoryProvider.seedDefaultCategories();
  await paymentTypeProvider.seedDefaultPaymentTypes();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => themeProvider),
        ChangeNotifierProvider(create: (_) => AccountProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => PaymentTypeProvider()),
        ChangeNotifierProvider(create: (_) => TransactionProvider()),
        ChangeNotifierProvider(create: (_) => BudgetProvider()),
        ChangeNotifierProvider(create: (_) => RecurringTransactionProvider()),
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