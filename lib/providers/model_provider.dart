import 'package:flutter/foundation.dart';
import '../models/model.dart';
import '../database/model_database.dart';

/// Provider for managing transaction models (templates)
class ModelProvider extends ChangeNotifier {
  final ModelDatabase _modelDatabase = ModelDatabase();
  List<TransactionModel> _models = [];
  String? _error;

  List<TransactionModel> get models => _models;
  String? get error => _error;

  /// Load all models from database
  Future<void> loadModels() async {
    try {
      _models = await _modelDatabase.getModels();
      _error = null;
    } catch (e) {
      _error = 'Failed to load models: $e';
    }
    notifyListeners();
  }

  /// Create a new model
  Future<bool> createModel(TransactionModel model) async {
    try {
      // Check for duplicate name
      final exists = await _modelDatabase.modelNameExists(model.name);
      if (exists) {
        _error = 'A model with this name already exists';
        notifyListeners();
        return false;
      }

      final success = await _modelDatabase.insertModel(model);
      if (success) {
        await loadModels();
        _error = null;
        return true;
      } else {
        _error = 'Failed to create model';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Failed to create model: $e';
      notifyListeners();
      return false;
    }
  }

  /// Update an existing model
  Future<bool> updateModel(TransactionModel model) async {
    try {
      // Check for duplicate name (excluding current model)
      final exists = await _modelDatabase.modelNameExists(
        model.name,
        excludeId: model.id,
      );
      if (exists) {
        _error = 'A model with this name already exists';
        notifyListeners();
        return false;
      }

      final success = await _modelDatabase.updateModel(model);
      if (success) {
        await loadModels();
        _error = null;
        return true;
      } else {
        _error = 'Failed to update model';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Failed to update model: $e';
      notifyListeners();
      return false;
    }
  }

  /// Delete a model
  Future<bool> deleteModel(String id) async {
    try {
      final success = await _modelDatabase.deleteModel(id);
      if (success) {
        await loadModels();
        _error = null;
        return true;
      } else {
        _error = 'Failed to delete model';
        notifyListeners();
        return false;
      }
    } catch (e) {
      _error = 'Failed to delete model: $e';
      notifyListeners();
      return false;
    }
  }

  /// Get a model by ID
  Future<TransactionModel?> getModelById(String id) async {
    try {
      return await _modelDatabase.getModelById(id);
    } catch (e) {
      _error = 'Failed to get model: $e';
      notifyListeners();
      return null;
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
