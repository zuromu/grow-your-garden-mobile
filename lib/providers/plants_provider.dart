import 'package:material_ui/material_ui.dart';

import '../models/plant.dart';
import '../services/plant_service.dart';

/// Keeps the current directory filters and remote plant results together.
class PlantsProvider extends ChangeNotifier {
  PlantsProvider(this._service);
  final PlantService _service;

  static const categories = <String, String>{
    'all': 'All', 'herbs': 'Herbs', 'vegetables': 'Vegetables', 'flowers': 'Flowers',
  };
  static const difficulties = <String, String>{
    '': 'Any level', 'easy': 'Easy', 'medium': 'Medium', 'hard': 'Hard',
  };

  String category = 'all';
  String difficulty = '';
  String query = '';
  bool loading = true;
  Object? error;
  List<Plant> plants = [];
  int _request = 0;
  bool _disposed = false;

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _service.getPlants(category: category, difficulty: difficulty, query: query);
      if (_disposed || request != _request) return;
      plants = result;
    } catch (e) {
      if (_disposed || request != _request) return;
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> setCategory(String value) { category = value; return load(); }
  Future<void> setDifficulty(String value) { difficulty = value; return load(); }
  Future<void> setQuery(String value) { query = value; return load(); }

  @override
  void dispose() { _disposed = true; super.dispose(); }
}
