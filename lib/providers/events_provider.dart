import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/event.dart';
import '../services/event_service.dart';

/// State for the Events list: the filter and search, plus loading / data / error.
class EventsProvider extends ChangeNotifier {
  EventsProvider(this._serviceFor);

  // Gives a service with the current login token.
  final EventService Function() _serviceFor;

  String filter = 'upcoming';
  String query = '';
  bool loading = true;
  List<Event> events = [];
  Object? error;
  // True when the server can't be reached and we show the list saved last time
  bool offline = false;

  // Counts requests, so an old slow answer can't overwrite a newer one.
  int _request = 0;
  bool _disposed = false;

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _serviceFor().getEventsJson(filter: filter, query: query);
      if (request != _request || _disposed) return;
      events = _parse(data);
      offline = false;
      if (_cacheable) _saveCache(jsonEncode(data));
    } catch (e) {
      // No connection (no status code): fall back to the list saved last time
      final noConnection = e is ApiException && e.statusCode == null;
      final cached = noConnection && _cacheable ? await _readCache() : null;
      if (request != _request || _disposed) return;
      if (cached != null) {
        events = _parse(jsonDecode(cached) as List);
        offline = true;
      } else {
        error = e;
      }
    }
    loading = false;
    notifyListeners();
  }

  List<Event> _parse(List<dynamic> data) =>
      data.map((item) => Event.fromJson(item as Map<String, dynamic>)).toList();

  // Only the plain lists are saved. Searches change too often, and "My events" belongs to one user.
  bool get _cacheable => query.isEmpty && filter != 'mine';
  String get _cacheKey => 'events_cache_$filter';

  // The cache is a bonus: if saving or reading fails, the page still works without it
  Future<void> _saveCache(String json) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, json);
    } catch (_) {}
  }

  Future<String?> _readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_cacheKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> setFilter(String value) {
    filter = value;
    return load();
  }

  Future<void> setQuery(String value) {
    query = value;
    return load();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}