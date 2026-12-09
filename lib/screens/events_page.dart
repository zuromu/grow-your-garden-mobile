import 'dart:async';

import 'package:go_router/go_router.dart';
import '../router/app_router.dart' show loginAndComeBack;
import '../router/routes.dart';
import 'package:material_ui/material_ui.dart';

import '../models/event.dart';
import '../services/event_service.dart';
import '../widgets/motion.dart';
import '../widgets/event_card.dart';

import 'event_detail_page.dart';
import 'event_form_page.dart';

import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../providers/events_provider.dart';

/// The Plant Event list: search, filters, cards, and every empty or error state from Figma.
class EventsPage extends StatefulWidget {
  const EventsPage({super.key, this.service});

  // Tests pass a service with a fake http client
  final EventService? service;

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  // Always uses the current login token, so logging in takes effect right away.
  EventService get _service =>
      widget.service ?? EventService(token: context.read<AuthProvider>().token);

  late final EventsProvider _events;
  final _searchController = TextEditingController();
  Timer? _searchTimer;

  static const _filters = {'upcoming': 'Upcoming', 'month': 'This month', 'mine': 'My events'};

  String? _token;

  @override
  void initState() {
    super.initState();
    _events = EventsProvider(() => _service);
  }

  // Load on start, and again whenever the user logs in or out (the tab stays alive)
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Nullable: tests build this page without an AuthProvider
    final token = context.watch<AuthProvider?>()?.token;
    if (token != _token || !_loadedOnce) {
      _token = token;
      _loadedOnce = true;
      _events.load();
    }
  }

  bool _loadedOnce = false;

  // Debounce: wait until the user stops typing for 300 ms, so we don't call the API on every letter
  void _onSearchChanged(String text) {
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 300), () => _events.setQuery(text.trim()));
  }

  Future<void> _host() async {
    if (_service.token == null) {
      showLoginSheet(context, 'Log in to host an event');
      return;
    }
    final created = await Navigator.push<Event>(
      context,
      MaterialPageRoute(builder: (context) => EventFormPage(service: _service)),
    );
    if (created == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Event hosted. It's on the Events page now.")));
    _events.load();
  }

  void _clearSearch() {
    _searchController.clear();
    _events.setQuery('');
  }

  // Who is logged in, so the detail page shows Edit and Delete to the host. Asked once per login.
  String? _username;
  String? _usernameToken;

  Future<String?> _myUsername() async {
    final token = _service.token;
    if (token == null) return null;
    if (_usernameToken != token) {
      try {
        _username = await _service.getMyUsername();
        _usernameToken = token;
      } on ApiException {
        return null;
      }
    }
    return _username;
  }

  Future<void> _openEvent(Event event) async {
    final username = await _myUsername();
    if (!mounted) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EventDetailPage(eventId: event.id!, service: _service, username: username),
      ),
    );
    if (!mounted) return;
    if (result == 'deleted') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Event deleted. It's off the Events page now.")));
    }
    // Load again so RSVP counts and deleted events are up to date
    _events.load();
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _searchController.dispose();
    _events.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _events,
      child: Scaffold(
        backgroundColor: eventPage,
        appBar: AppBar(
          title: const Text('Events'),
          backgroundColor: eventPage,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: FilledButton.icon(
                onPressed: _host,
                style: FilledButton.styleFrom(
                  backgroundColor: eventSoft,
                  foregroundColor: eventInk,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Host'),
              ),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _events.load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search by event or theme plant...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: eventTint,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Consumer rebuilds only this part when the provider changes
              Consumer<EventsProvider>(
                builder: (context, events, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _FilterPills(
                      options: _filters,
                      selected: events.filter,
                      onSelected: events.setFilter,
                    ),
                    const SizedBox(height: 12),
                    _list(events),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Loading, error, empty or the cards
  Widget _list(EventsProvider events) {
    if (events.loading) {
      return const Column(
        children: [EventCardSkeleton(), SizedBox(height: 16), EventCardSkeleton()],
      );
    }
    if (events.error != null) {
      return MessageBox(
        icon: Icons.close,
        title: "Couldn't load events",
        message: events.error.toString(),
        buttonLabel: 'Try again',
        onPressed: events.load,
      );
    }
    if (events.events.isEmpty) return _emptyState(events);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (events.offline) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: eventTint, borderRadius: BorderRadius.circular(16)),
            child: const Row(
              children: [
                Icon(Icons.cloud_off, color: eventBrand),
                SizedBox(width: 8),
                Expanded(child: Text("You're offline. These are the events saved last time.")),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        ..._groups(events),
      ],
    );
  }

  // Upcoming is split into "This month" and "Later" when both have events
  List<Widget> _groups(EventsProvider events) {
    final now = DateTime.now();
    bool thisMonth(Event e) {
      final d = e.startTime.toLocal();
      return d.year == now.year && d.month == now.month;
    }

    final soon = events.events.where(thisMonth).toList();
    final later = events.events.where((e) => !thisMonth(e)).toList();
    if (events.filter != 'upcoming' || soon.isEmpty || later.isEmpty) {
      return [_grid(events.events, featureFirst: true)];
    }
    Widget heading(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(text, style: const TextStyle(fontFamily: titleFont, fontSize: 20, color: eventInk)),
        );
    return [
      heading('This month'),
      _grid(soon, featureFirst: true),
      const SizedBox(height: 16),
      heading('Later'),
      _grid(later),
    ];
  }

  // Phone: the first event as a big card, the rest as compact rows (Figma).
  // Tablet (600 px or wider): two cards per row.
  Widget _grid(List<Event> items, {bool featureFirst = false}) => LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 600 ? 2 : 1;
          if (columns == 1) {
            return Column(children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                EnterUp(
                  key: ValueKey(items[i].id),
                  index: i,
                  child: Pressable(
                    child: featureFirst && i == 0
                        ? EventCard(event: items[i], onTap: () => _openEvent(items[i]))
                        : EventRow(event: items[i], onTap: () => _openEvent(items[i])),
                  ),
                ),
              ],
            ]);
          }
          final cardWidth = (constraints.maxWidth - 16 * (columns - 1)) / columns;
          return Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final event in items)
                SizedBox(
                  width: cardWidth,
                  child: Pressable(child: EventCard(event: event, onTap: () => _openEvent(event))),
                ),
            ],
          );
        },
      );

  // The right empty message for the search or filter the user picked
  Widget _emptyState(EventsProvider events) {
    if (events.query.isNotEmpty) {
      return MessageBox(
        icon: Icons.search,
        title: 'No events match "${events.query}"',
        message: 'Try another word, or search by a plant name like tomato.',
        buttonLabel: 'Clear search',
        onPressed: _clearSearch,
      );
    }
    if (events.filter == 'mine' && _service.token == null) {
      return MessageBox(
        icon: Icons.person_outline,
        title: 'Log in to see your events',
        message: 'Events you host or RSVP to will show up here.',
        buttonLabel: 'Log in',
        onPressed: () => context.push(AppRoutes.login, extra: loginAndComeBack),
      );
    }
    if (events.filter == 'month') {
      return MessageBox(
        icon: Icons.event_outlined,
        title: 'Nothing this month',
        message: 'Upcoming shows the events after this month.',
        buttonLabel: 'See upcoming',
        onPressed: () => events.setFilter('upcoming'),
      );
    }
    return MessageBox(
      icon: Icons.event_outlined,
      title: 'No upcoming events yet',
      message: 'Be the first to host one. Seed swaps, workshops and harvest days all count.',
      buttonLabel: 'Host an event',
      onPressed: _host,
    );
  }
}

/// The three filters as one soft pill with the chosen one in white, like Figma.
class _FilterPills extends StatelessWidget {
  const _FilterPills({required this.options, required this.selected, required this.onSelected});

  final Map<String, String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: eventTint, borderRadius: BorderRadius.circular(999)),
      child: Row(
        children: [
          for (final entry in options.entries)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(entry.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == entry.key ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      fontWeight: selected == entry.key ? FontWeight.w800 : FontWeight.w600,
                      color: selected == entry.key ? eventInk : eventInkSoft,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The soft box from Figma for empty and error states: icon, title, one sentence, one button.
class MessageBox extends StatelessWidget {
  const MessageBox({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: eventLine),
      ),
      child: Column(
        children: [
          CircleAvatar(backgroundColor: eventTint, child: Icon(icon, color: eventBrand)),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontFamily: titleFont, fontSize: 22, color: eventInk)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: eventInkSoft)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(backgroundColor: eventBrand, minimumSize: const Size(0, 48)),
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }
}