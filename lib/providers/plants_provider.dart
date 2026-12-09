import 'package:material_ui/material_ui.dart';

import '../models/plant.dart';
import '../services/plant_service.dart';

/// Keeps the current directory filters and remote plant results together.
/// The server is asked by search text only. Category and care level are
/// filtered here, so the filter sheet can show a live "Show N plants" count.
class PlantsProvider extends ChangeNotifier {
  PlantsProvider(this._service);
  final PlantService _service;

  static const categories = <String, String>{
    'all': 'All', 'herbs': 'Herbs', 'vegetables': 'Vegetables', 'flowers': 'Flowers',
  };
  static const difficulties = <String, String>{
    'easy': 'Easy', 'medium': 'Medium', 'hard': 'Hard',
  };

  String category = 'all';
  Set<String> levels = {};
  String query = '';
  bool loading = true;
  Object? error;
  List<Plant> _all = [];
  int _request = 0;
  bool _disposed = false;

  List<Plant> get plants => matching(category, levels);

  /// Plants that pass a category and a set of care levels (empty set = any level).
  List<Plant> matching(String category, Set<String> levels) => _all.where((plant) =>
    (category == 'all' || plant.category == category) &&
    (levels.isEmpty || levels.contains(plant.difficulty))).toList();

  /// Number of active filters: a category counts as 1, plus 1 per care level.
  int get activeCount => (category == 'all' ? 0 : 1) + levels.length;

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _service.getPlants(query: query);
      if (_disposed || request != _request) return;
      _all = result;
    } catch (e) {
      if (_disposed || request != _request) return;
      error = e;
    }
    loading = false;
    notifyListeners();
  }

  void setCategory(String value) { category = value; notifyListeners(); }
  void apply(String newCategory, Set<String> newLevels) {
    category = newCategory;
    levels = {...newLevels};
    notifyListeners();
  }
  void removeLevel(String value) { levels = {...levels}..remove(value); notifyListeners(); }
  void clearFilters() { category = 'all'; levels = {}; notifyListeners(); }
  Future<void> setQuery(String value) { query = value; return load(); }

  @override
  void dispose() { _disposed = true; super.dispose(); }
}
