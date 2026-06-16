import 'package:flutter/foundation.dart';
import '../models/event.dart';
import '../models/transaction.dart';
import '../database/event_database.dart';
import '../database/transaction_database.dart';

/// Provider class for managing Event state
class EventProvider with ChangeNotifier {
  final EventDatabase _eventDatabase = EventDatabase();
  final TransactionDatabase _transactionDatabase = TransactionDatabase();

  List<Event> _events = [];
  bool _isLoading = false;
  String? _error;

  List<Event> get events => _events;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadEvents() async {
    _setLoading(true);
    try {
      _events = await _eventDatabase.getAllEvents();
      debugPrint('[EventProvider] Loaded ${_events.length} events');
      _error = null;
    } catch (e) {
      debugPrint('[EventProvider] Load error: $e');
      _error = 'Failed to load events: $e';
    } finally {
      _setLoading(false);
    }
  }

  /// Create a new event with validation
  Future<bool> createEvent({
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    String? note,
  }) async {
    try {
      // Validate: name not empty
      if (name.trim().isEmpty) {
        _error = 'Event name cannot be empty';
        notifyListeners();
        return false;
      }

      // Validate: start date before end date
      if (startDate.isAfter(endDate)) {
        _error = 'Start date must be before end date';
        notifyListeners();
        return false;
      }

      // Validate: no overlapping events with same name
      final overlapping = await _eventDatabase.getOverlappingEvents(
        name.trim(),
        startDate,
        endDate,
      );
      if (overlapping.isNotEmpty) {
        _error =
            'An event with this name already exists in the same date range';
        notifyListeners();
        return false;
      }

      debugPrint('[EventProvider] Creating: $name');
      final event = Event(
        name: name.trim(),
        startDate: startDate,
        endDate: endDate,
        note: note?.trim(),
      );
      await _eventDatabase.insertEvent(event);
      await loadEvents();
      return true;
    } catch (e) {
      debugPrint('[EventProvider] Create error: $e');
      _error = 'Failed to create event: $e';
      notifyListeners();
      return false;
    }
  }

  /// Edit an existing event with validation
  Future<bool> editEvent({
    required String id,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    String? note,
  }) async {
    try {
      // Validate: name not empty
      if (name.trim().isEmpty) {
        _error = 'Event name cannot be empty';
        notifyListeners();
        return false;
      }

      // Validate: start date before end date
      if (startDate.isAfter(endDate)) {
        _error = 'Start date must be before end date';
        notifyListeners();
        return false;
      }

      // Validate: no overlapping events with same name (excluding current)
      final overlapping = await _eventDatabase.getOverlappingEvents(
        name.trim(),
        startDate,
        endDate,
        excludeId: id,
      );
      if (overlapping.isNotEmpty) {
        _error =
            'An event with this name already exists in the same date range';
        notifyListeners();
        return false;
      }

      debugPrint('[EventProvider] Updating: $id');
      final existing = await _eventDatabase.getEventById(id);
      if (existing == null) {
        _error = 'Event not found';
        notifyListeners();
        return false;
      }

      final updated = existing.copyWith(
        name: name.trim(),
        startDate: startDate,
        endDate: endDate,
        note: note?.trim(),
      );
      await _eventDatabase.updateEvent(updated);
      await loadEvents();
      return true;
    } catch (e) {
      debugPrint('[EventProvider] Update error: $e');
      _error = 'Failed to update event: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete an event (with option to unlink transactions)
  Future<bool> deleteEvent(String id, {bool unlinkTransactions = false}) async {
    try {
      debugPrint('[EventProvider] Deleting: $id');

      // Check if transactions are linked
      final txCount = await _eventDatabase.getTransactionCountForEvent(id);
      if (txCount > 0 && !unlinkTransactions) {
        _error = 'Cannot delete: $txCount transaction(s) linked. Unlink first.';
        notifyListeners();
        return false;
      }

      // Unlink transactions if requested
      if (unlinkTransactions) {
        await _eventDatabase.unlinkTransactionsFromEvent(id);
      }

      await _eventDatabase.deleteEvent(id);
      await loadEvents();
      return true;
    } catch (e) {
      debugPrint('[EventProvider] Delete error: $e');
      _error = 'Failed to delete event: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get event by ID
  Future<Event?> getEventById(String id) async {
    try {
      return await _eventDatabase.getEventById(id);
    } catch (e) {
      debugPrint('[EventProvider] GetById error: $e');
      return null;
    }
  }

  /// Get transactions for a specific event
  Future<List<Transaction>> getTransactionsForEvent(String eventId) async {
    try {
      final event = await _eventDatabase.getEventById(eventId);
      if (event == null) return [];

      return await _transactionDatabase.getTransactionsByDateRange(
        event.startDate,
        event.endDate,
      );
    } catch (e) {
      debugPrint('[EventProvider] GetTransactions error: $e');
      return [];
    }
  }

  /// Get transactions linked to a specific event by event_id
  Future<List<Transaction>> getLinkedTransactionsForEvent(
    String eventId,
  ) async {
    try {
      return await _transactionDatabase
          .getFilteredTransactions(
            startDate: DateTime(2020),
            endDate: DateTime.now().add(const Duration(days: 365)),
          )
          .then((txs) => txs.where((t) => t.eventId == eventId).toList());
    } catch (e) {
      debugPrint('[EventProvider] GetLinkedTransactions error: $e');
      return [];
    }
  }

  /// Get events containing a specific date (for auto-suggest)
  Future<List<Event>> getEventsForDate(DateTime date) async {
    try {
      return await _eventDatabase.getEventsContainingDate(date);
    } catch (e) {
      debugPrint('[EventProvider] GetEventsForDate error: $e');
      return [];
    }
  }

  /// Get event name by ID
  String? getEventName(String? eventId) {
    if (eventId == null) return null;
    try {
      return _events.firstWhere((e) => e.id == eventId).name;
    } catch (_) {
      return null;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}
