import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import 'export_service.dart';
import 'error_handler.dart';
import '../providers/transaction_provider.dart';
import '../providers/category_provider.dart';
import '../providers/account_provider.dart';
import '../providers/payment_type_provider.dart';
import '../providers/event_provider.dart';
import '../providers/place_provider.dart';
import '../models/category.dart';
import '../models/account.dart';
import '../models/payment_type.dart';
import '../models/event.dart';
import '../models/place.dart';

/// Service for managing scheduled CSV/PDF export.
/// Triggers on app open based on user frequency preference.
class ScheduledExportService {
  static const String _keyEnabled = 'scheduled_export_enabled';
  static const String _keyFrequency = 'scheduled_export_frequency';
  static const String _keyFormat = 'scheduled_export_format';
  static const String _keyLastExport = 'scheduled_export_last';
  static const String _keyFolder = 'scheduled_export_folder';

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyEnabled) ?? false;
  }

  static Future<String> getFrequency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyFrequency) ?? 'weekly';
  }

  static Future<String> getFormat() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyFormat) ?? 'csv';
  }

  static Future<DateTime?> getLastExportTime() async {
    final prefs = await SharedPreferences.getInstance();
    final ts = prefs.getInt(_keyLastExport);
    if (ts == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ts);
  }

  static Future<void> enable(String frequency, String format, {String? folder}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, true);
    await prefs.setString(_keyFrequency, frequency);
    await prefs.setString(_keyFormat, format);
    if (folder != null) await prefs.setString(_keyFolder, folder);
  }

  static Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, false);
  }

  static Future<bool> shouldRun() async {
    final enabled = await isEnabled();
    if (!enabled) return false;
    final last = await getLastExportTime();
    if (last == null) return true;
    final freq = await getFrequency();
    final interval = _getIntervalDays(freq);
    return DateTime.now().difference(last).inDays >= interval;
  }

  static int _getIntervalDays(String frequency) {
    switch (frequency) {
      case 'daily': return 1;
      case 'weekly': return 7;
      case 'monthly': return 30;
      default: return 7;
    }
  }

  static Future<void> executeExportIfNeeded() async {
    if (!await shouldRun()) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('scheduled_export_pending', true);
  }

  static Future<String?> runExport(BuildContext context) async {
    try {
      final format = await getFormat();
      if (!context.mounted) return null;
      final exportService = ExportService();

      final txProvider = Provider.of<TransactionProvider>(context, listen: false);
      final catProvider = Provider.of<CategoryProvider>(context, listen: false);
      final accProvider = Provider.of<AccountProvider>(context, listen: false);
      final ptProvider = Provider.of<PaymentTypeProvider>(context, listen: false);
      final eventProvider = Provider.of<EventProvider>(context, listen: false);
      final placeProvider = Provider.of<PlaceProvider>(context, listen: false);

      final transactions = txProvider.transactions;
      if (transactions.isEmpty) return null;

      final categories = <String, Category>{};
      for (final c in catProvider.categories) {
        categories[c.id] = c;
      }
      final accounts = <String, Account>{};
      for (final a in accProvider.accounts) {
        accounts[a.id] = a;
      }
      final paymentTypes = <String, PaymentType>{};
      for (final pt in ptProvider.paymentTypes) {
        paymentTypes[pt.id] = pt;
      }
      final events = <String, Event>{};
      for (final e in eventProvider.events) {
        events[e.id] = e;
      }
      final places = <String, Place>{};
      for (final p in placeProvider.places) {
        places[p.id] = p;
      }

      File? file;
      if (format == 'pdf') {
        file = await exportService.exportToPDF(
          transactions: transactions,
          categories: categories,
          accounts: accounts,
          paymentTypes: paymentTypes,
          events: events,
          places: places,
        );
      } else {
        file = await exportService.exportToCSV(
          transactions: transactions,
          categories: categories,
          accounts: accounts,
          paymentTypes: paymentTypes,
          events: events,
          places: places,
        );
      }

      if (file != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_keyLastExport, DateTime.now().millisecondsSinceEpoch);
        await prefs.setBool('scheduled_export_pending', false);
        return file.path;
      }
      return null;
    } catch (e, stack) {
      await ErrorHandler.logError('ScheduledExport', e, stack);
      return null;
    }
  }

  static Future<bool> isPending() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('scheduled_export_pending') ?? false;
  }
}