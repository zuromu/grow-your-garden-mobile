import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/event.dart';
import '../services/event_service.dart';
import '../widgets/event_card.dart';

import 'event_detail_page.dart';
import 'event_form_page.dart';

import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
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

  @override
  void initState() {
    super.initState();
    _events = EventsProvider(() => _service);
    _events.load();
  }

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

  Future<void> _openEvent(Event event) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => EventDetailPage(eventId: event.id!, service: _service)),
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
        appBar: AppBar(title: const Text('Events'), backgroundColor: Colors.white),
        body: RefreshIndicator(
          onRefresh: _events.load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search by event or theme plant...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(999)),
                ),
              ),
              const SizedBox(height: 12),
              // Consumer rebuilds only this part when the provider changes
              Consumer<EventsProvider>(
                builder: (context, events, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final entry in _filters.entries)
                          ChoiceChip(
                            label: Text(entry.value),
                            selected: events.filter == entry.key,
                            selectedColor: eventSoft,
                            onSelected: (_) => events.setFilter(entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _list(events),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _host,
          backgroundColor: eventBrand,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('Host an event'),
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
        // Phone: one card per row. Tablet (600 px or wider): two.
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 600 ? 2 : 1;
            final cardWidth = (constraints.maxWidth - 16 * (columns - 1)) / columns;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final event in events.events)
                  SizedBox(
                    width: cardWidth,
                    child: EventCard(event: event, onTap: () => _openEvent(event)),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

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
        onPressed: () {},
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

/// The dashed box from Figma for empty and error states: icon, title, one sentence, one button.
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
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: eventInk.withValues(alpha: 0.3), width: 2),
      ),
      child: Column(
        children: [
          CircleAvatar(backgroundColor: eventTint, child: Icon(icon, color: eventBrand)),
          const SizedBox(height: 12),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: eventInk)),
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