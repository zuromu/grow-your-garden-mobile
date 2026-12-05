import 'package:material_ui/material_ui.dart';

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

  // Counts requests, so an old slow answer can't overwrite a newer one.
  int _request = 0;
  bool _disposed = false;

  Future<void> load() async {
    final request = ++_request;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _serviceFor().getEvents(filter: filter, query: query);
      if (request != _request || _disposed) return;
      events = result;
    } catch (e) {
      if (request != _request || _disposed) return;
      error = e;
    }
    loading = false;
    notifyListeners();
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