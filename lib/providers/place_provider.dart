import 'package:flutter/foundation.dart';
import '../models/place.dart';
import '../database/place_database.dart';

/// Provider class for managing Place state
class PlaceProvider with ChangeNotifier {
  final PlaceDatabase _database = PlaceDatabase();

  List<Place> _places = [];
  bool _isLoading = false;
  String? _error;

  List<Place> get places => _places;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadPlaces() async {
    _setLoading(true);
    try {
      _places = await _database.getAll();
      debugPrint('[PlaceProvider] Loaded ${_places.length} places');
      _error = null;
    } catch (e) {
      debugPrint('[PlaceProvider] Load error: $e');
      _error = 'Failed to load places: $e';
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> addPlace(Place place) async {
    try {
      debugPrint('[PlaceProvider] Adding: ${place.name}');
      await _database.insert(place);
      await loadPlaces();
      return true;
    } catch (e) {
      debugPrint('[PlaceProvider] Add error: $e');
      _error = 'Failed to add place: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updatePlace(Place place) async {
    try {
      debugPrint('[PlaceProvider] Updating: ${place.id}');
      await _database.update(place);
      await loadPlaces();
      return true;
    } catch (e) {
      debugPrint('[PlaceProvider] Update error: $e');
      _error = 'Failed to update place: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deletePlace(String id) async {
    try {
      debugPrint('[PlaceProvider] Deleting: $id');
      await _database.delete(id);
      await loadPlaces();
      return true;
    } catch (e) {
      debugPrint('[PlaceProvider] Delete error: $e');
      _error = 'Failed to delete place: $e';
      notifyListeners();
      return false;
    }
  }

  /// Check if a place can be deleted (not linked to any transactions)
  Future<bool> canDeletePlace(String placeId) async {
    final count = await _database.countTransactionsWithPlace(placeId);
    return count == 0;
  }

  /// Get place name by ID
  String? getPlaceName(String? placeId) {
    if (placeId == null) return null;
    try {
      return _places.firstWhere((p) => p.id == placeId).name;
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
