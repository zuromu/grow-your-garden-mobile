import '../router/app_router.dart' show loginAndComeBack;
import '../router/routes.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/event.dart';
import '../services/event_service.dart';
import '../theme/app_theme.dart';
import '../widgets/event_card.dart';
import 'event_form_page.dart';
import 'events_page.dart';

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December'];

/// "Saturday, 7 November 2026"
String longDate(DateTime date) {
  final d = date.toLocal();
  return '${_days[d.weekday - 1]}, ${d.day} ${_monthNames[d.month - 1]} ${d.year}';
}

/// The "Log in to ..." bottom sheet from Figma, used before RSVP and before hosting.
void showLoginSheet(BuildContext context, String title) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => _SheetBody(
      title: title,
      children: [
        const Text("You need an account for this. You'll come right back here after logging in."),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            Navigator.pop(sheetContext);
            // Login comes back here when it is done (the route pops after login)
            GoRouter.of(context).push(AppRoutes.login, extra: loginAndComeBack);
          },
          style: FilledButton.styleFrom(backgroundColor: eventBrand, minimumSize: const Size.fromHeight(48)),
          child: const Text('Log in'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => Navigator.pop(sheetContext),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: const Text('Not now'),
        ),
      ],
    ),
  );
}

/// One event: photo, info, what to bring, host, and the sticky RSVP or host bar from Figma.
class EventDetailPage extends StatefulWidget {
  const EventDetailPage({super.key, required this.eventId, this.service, this.username});

  final String eventId;
  final EventService? service;
  // The logged-in user's username, null for guests. Used to know if this user is the host.
  final String? username;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  // Uses the current login: if you logged in from this page (the RSVP sheet),
  // the next RSVP must carry the new token, not the one the page opened with.
  EventService get _service {
    final given = widget.service;
    final token = context.read<AuthProvider?>()?.token;
    if (given != null && (given.token != null || token == null)) return given;
    return EventService(token: token);
  }

  String? _lastToken;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final token = context.watch<AuthProvider?>()?.token;
    if (_lastToken != null || token != null) {
      if (token != _lastToken && _started) setState(() => _future = _service.getEvent(widget.eventId));
    }
    _lastToken = token;
    _started = true;
  }

  bool _started = false;
  late Future<Event> _future = _service.getEvent(widget.eventId);
  // The newest copy of the event after an RSVP, shown instead of the loaded one
  Event? _event;
  bool _busy = false;

  void _reload() {
    setState(() {
      _event = null;
      _future = _service.getEvent(widget.eventId);
    });
  }

  bool get _loggedIn => _service.token != null;

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _rsvp(Event event, bool going) async {
    if (going) HapticFeedback.mediumImpact();
    // Change the screen right away, then undo it if the server says no
    setState(() {
      _busy = true;
      _event = _copyWithGoing(event, going);
    });
    try {
      final saved = await _service.rsvp(event.id!, going: going);
      if (!mounted) return;
      setState(() => _event = saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _event = event);
      _toast("Couldn't save your RSVP. ${error.message}");
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Event _copyWithGoing(Event e, bool going) => Event(
        id: e.id, name: e.name, description: e.description, location: e.location,
        startTime: e.startTime, endTime: e.endTime, whatToBring: e.whatToBring,
        themePlant: e.themePlant, themePlantName: e.themePlantName, coverPhotoUrl: e.coverPhotoUrl,
        host: e.host, status: e.status, coverUrl: e.coverUrl,
        goingCount: e.goingCount + (going ? 1 : -1), isGoing: going,
      );

  void _askToLogIn() => showLoginSheet(context, 'Log in to RSVP');


  void _askToCancel(Event event) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => _SheetBody(
        title: "You're going",
        children: [
          Text('${longDate(event.startTime)} · ${eventTimeRange(event)}'),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.close, color: Color(0xFFC9343F)),
            title: const Text('Cancel my RSVP', style: TextStyle(color: Color(0xFFC9343F))),
            onTap: () {
              Navigator.pop(sheetContext);
              _rsvp(event, false);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _edit(Event event) async {
    final saved = await Navigator.push<Event>(
      context,
      MaterialPageRoute(builder: (context) => EventFormPage(service: _service, event: event)),
    );
    if (saved == null || !mounted) return;
    setState(() => _event = saved);
    _toast('Changes saved');
  }

  Future<void> _confirmDelete(Event event) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this event?'),
        content: const Text("This can't be undone. Everyone who RSVP'd will lose it from their list."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE65E68)),
            child: const Text('Yes, delete'),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    try {
      await _service.deleteEvent(event.id!);
      if (!mounted) return;
      // The list page shows the "Event deleted" toast
      Navigator.pop(context, 'deleted');
    } on ApiException catch (error) {
      if (mounted) _toast(error.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Event>(
      future: _future,
      builder: (context, snapshot) {
        final event = _event ?? snapshot.data;
        Widget body;
        Widget? bottom;
        if (snapshot.connectionState != ConnectionState.done && event == null) {
          body = const Center(child: CircularProgressIndicator(color: eventBrand));
        } else if (snapshot.hasError && event == null) {
          final error = snapshot.error;
          final gone = error is ApiException && error.statusCode == 404;
          body = Padding(
            padding: const EdgeInsets.all(16),
            child: MessageBox(
              icon: gone ? Icons.event_busy_outlined : Icons.close,
              title: gone ? "This event isn't here anymore" : "Couldn't load this event",
              message: gone ? 'The host may have deleted it. Have a look at the other events.' : error.toString(),
              buttonLabel: gone ? 'Back to events' : 'Try again',
              onPressed: gone ? () => Navigator.pop(context) : _reload,
            ),
          );
        } else {
          body = _content(event!);
          bottom = _bottomBar(event);
        }
        final loaded = event != null;
        return Scaffold(
          backgroundColor: loaded ? Colors.white : eventPage,
          // The loaded page has its own floating back button over the photo
          appBar: loaded
              ? null
              : AppBar(
                  title: const Text('Back to events',
                      style: TextStyle(fontFamily: bodyFont, fontSize: 17, fontWeight: FontWeight.w800)),
                  backgroundColor: eventPage,
                ),
          body: body,
          bottomNavigationBar: bottom,
        );
      },
    );
  }

  Widget _content(Event event) {
    final bring = event.whatToBring.split('\n').map((line) => line.trim()).where((line) => line.isNotEmpty);
    final top = MediaQuery.paddingOf(context).top;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // Photo with floating back and share buttons, and the sheet's rounded top over its bottom edge
        Stack(
          children: [
            EventCover(event: event, height: 320),
            // A soft light fade at the top so the phone's clock stays readable over the photo
            const Positioned(left: 0, right: 0, top: 0, height: 110, child: IgnorePointer(child: DecoratedBox(
              decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0x99FFFFFF), Color(0x00FFFFFF)])),
            ))),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 24,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
              ),
            ),
            Positioned(
              left: 16,
              top: top + 8,
              child: _RoundButton(icon: Icons.arrow_back, tooltip: 'Back to events', onTap: () => Navigator.maybePop(context)),
            ),
            Positioned(
              right: 16,
              top: top + 8,
              child: _RoundButton(icon: Icons.share_outlined, tooltip: 'Copy link', onTap: () => _copyLink(event)),
            ),
          ],
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (event.themePlantName != null) ...[PlantTag(name: event.themePlantName!), const SizedBox(height: 12)],
              Text(event.name, style: const TextStyle(fontFamily: titleFont, fontSize: 32, height: 1.2, color: eventInk)),
              const SizedBox(height: 14),
              // Tapping the host opens their profile
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: event.host.isEmpty ? null : () => context.push(AppRoutes.profile(event.host)),
                child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: eventPink,
                    child: Text(event.host.isEmpty ? '?' : event.host[0].toUpperCase(),
                        style: const TextStyle(color: eventInk, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Hosted by', style: TextStyle(fontSize: 12, color: eventInkSoft)),
                      Text(event.host, style: const TextStyle(fontWeight: FontWeight.w800, color: eventInk)),
                    ],
                  ),
                ],
              )),
              const SizedBox(height: 16),
              _tile(Icons.calendar_today_outlined, longDate(event.startTime), eventTimeRange(event)),
              _tile(Icons.place_outlined, event.location, null),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.event_available_outlined, size: 18, color: eventInk),
                    label: const Text('Add to calendar'),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: eventLine),
                    shape: const StadiumBorder(),
                    onPressed: () => _open(_calendarUrl(event)),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.place_outlined, size: 18, color: eventInk),
                    label: const Text('Open in Maps'),
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: eventLine),
                    shape: const StadiumBorder(),
                    onPressed: () => _open(Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': event.location})),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('About', style: _heading),
              const SizedBox(height: 8),
              Text(event.description, style: const TextStyle(color: eventInkSoft, height: 1.5, fontSize: 16)),
              if (bring.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text('What to bring', style: _heading),
                const SizedBox(height: 10),
                for (final item in bring) _bringItem(item),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // Copies the website link of this event, so it can be pasted into a chat
  Future<void> _copyLink(Event event) async {
    await Clipboard.setData(ClipboardData(text: '${EventService.baseUrl}/events/${event.id}/'));
    if (mounted) _toast('Link copied. Paste it anywhere to share the event.');
  }

  Widget _bringItem(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(color: eventTint, borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.check, size: 16, color: eventBrand),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(color: eventInk, height: 1.4))),
          ],
        ),
      );

  // Opens a link in the phone's browser or Maps app
  Future<void> _open(Uri url) async {
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't open that link.")));
    }
  }

  // A Google Calendar "new event" link filled in from the event
  Uri _calendarUrl(Event event) {
    String stamp(DateTime d) {
      final u = d.toUtc();
      String two(int n) => n.toString().padLeft(2, '0');
      return '${u.year}${two(u.month)}${two(u.day)}T${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
    }

    final end = event.endTime ?? event.startTime.add(const Duration(hours: 2));
    return Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': event.name,
      'dates': '${stamp(event.startTime)}/${stamp(end)}',
      'location': event.location,
      'details': event.description,
    });
  }

  static const _heading = TextStyle(fontFamily: titleFont, fontSize: 20, color: eventInk);

  // An info row with the lilac icon square from Figma
  Widget _tile(IconData icon, String title, String? subtitle) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: eventLilac, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, size: 22, color: eventInk),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: eventInk)),
                  if (subtitle != null) Text(subtitle, style: const TextStyle(fontSize: 13, color: eventInkSoft)),
                ],
              ),
            ),
          ],
        ),
      );


  // The sticky bar at the bottom: what the user can do depends on who they are and when the event is
  Widget _bottomBar(Event event) {
    final isHost = widget.username != null && widget.username == event.host;
    final Widget left;
    final Widget right;
    if (isHost) {
      left = Expanded(
        child: OutlinedButton(
          onPressed: () => _edit(event),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          child: const Text('Edit event'),
        ),
      );
      right = Expanded(
        child: FilledButton(
          onPressed: () => _confirmDelete(event),
          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE65E68), minimumSize: const Size.fromHeight(48)),
          child: const Text('Delete event'),
        ),
      );
    } else {
      String count = event.isGoing ? 'You + ${event.goingCount - 1} going' : '${event.goingCount} going';
      String label = 'RSVP';
      VoidCallback? onPressed;
      if (event.status == 'ended') {
        count = '${event.goingCount} went';
        label = 'Ended';
      } else if (event.status == 'happening') {
        count = 'Happening now';
        label = 'RSVPs closed';
      } else if (_busy) {
        label = event.isGoing ? 'Going ✓' : 'RSVP';
      } else if (!_loggedIn) {
        onPressed = _askToLogIn;
      } else if (event.isGoing) {
        label = 'Going ✓';
        onPressed = () => _askToCancel(event);
      } else {
        onPressed = () => _rsvp(event, true);
      }
      left = Expanded(child: Text(count, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: eventInk)));
      right = FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: event.isGoing ? eventSoft : eventBrand,
          foregroundColor: event.isGoing ? eventInk : Colors.white,
          minimumSize: const Size(120, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24),
        ),
        // Fades between RSVP and Going ✓ instead of jumping
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(label, key: ValueKey(label)),
        ),
      );
    }
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: isHost ? eventTint : Colors.white,
          border: const Border(top: BorderSide(color: eventLine)),
        ),
        child: Row(children: [left, const SizedBox(width: 12), right]),
      ),
    );
  }
}

/// Title and content for the bottom sheets (log in, cancel RSVP).
class _SheetBody extends StatelessWidget {
  const _SheetBody({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontFamily: titleFont, fontSize: 24, color: eventInk)),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}
/// A white circle button that sits on top of the photo.
class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 1,
        child: IconButton(tooltip: tooltip, onPressed: onTap, icon: Icon(icon, color: eventInk)),
      );
}
