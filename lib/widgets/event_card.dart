import 'package:material_ui/material_ui.dart';
import 'motion.dart';

import '../models/event.dart';
import '../theme/app_theme.dart';

// Colours from the website and the Figma design system
const eventBrand = Color(0xFF17653B);
const eventInk = Color(0xFF17241B);
const eventInkSoft = Color(0xFF536057);
const eventPage = Color(0xFFEEF0EA);
const eventTint = Color(0xFFE8F7DF);
const eventSoft = Color(0xFFBEFFB8);
const eventPink = Color(0xFFFFB8B9);
const eventLilac = Color(0xFFD1D4FF);
const eventLine = Color(0xFFC1C8C1);

const _months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

String twoDigits(int n) => n.toString().padLeft(2, '0');

/// "09:00-12:00", or just "09:00" when there is no end time.
String eventTimeRange(Event event) {
  final start = event.startTime.toLocal();
  final text = '${twoDigits(start.hour)}:${twoDigits(start.minute)}';
  if (event.endTime == null) return text;
  final end = event.endTime!.toLocal();
  return '$text-${twoDigits(end.hour)}:${twoDigits(end.minute)}';
}

/// The photo, or a green box with a sprout when the event has no photo.
class EventCover extends StatelessWidget {
  const EventCover({super.key, required this.event, required this.height});

  final Event event;
  final double height;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      color: eventTint,
      alignment: Alignment.center,
      child: const Icon(Icons.spa_outlined, size: 40, color: eventBrand),
    );
    // Hero: the same photo flies from the card to the detail page
    return Hero(
      tag: 'event-cover-${event.id}',
      child: event.coverUrl.isEmpty
          ? placeholder
          : Image.network(
              event.coverUrl,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              // Soft green while the photo downloads, then it fades in
              frameBuilder: (context, child, frame, sync) => sync
                  ? child
                  : AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                      child: child,
                    ),
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : Container(height: height, color: eventTint),
              errorBuilder: (context, error, stack) => placeholder,
            ),
    );
  }
}

/// The small white box with the day and month on top of the photo.
class DateBadge extends StatelessWidget {
  const DateBadge({super.key, required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final local = date.toLocal();
    return Container(
      width: 45,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(twoDigits(local.day),
              style: const TextStyle(fontFamily: titleFont, fontSize: 22, height: 1.1, color: eventInk)),
          Text(_months[local.month - 1],
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: eventBrand)),
        ],
      ),
    );
  }
}

/// One event in the list, like the Event Card in Figma.
class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, required this.onTap});

  final Event event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: eventLine),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                EventCover(event: event, height: 214),
                Positioned(left: 12, top: 12, child: DateBadge(date: event.startTime)),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (event.themePlantName != null) ...[
                    PlantTag(name: event.themePlantName!),
                    const SizedBox(height: 8),
                  ],
                  Text(event.name,
                      style: const TextStyle(fontFamily: titleFont, fontSize: 24, height: 1.25, color: eventInk)),
                  const SizedBox(height: 8),
                  _MetaRow(icon: Icons.schedule, text: eventTimeRange(event)),
                  const SizedBox(height: 4),
                  _MetaRow(icon: Icons.place_outlined, text: event.location),
                  const SizedBox(height: 16),
                  Text(
                    event.isGoing ? 'You + ${event.goingCount - 1} going' : '${event.goingCount} going',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: eventInkSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _days = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

/// A compact event row (Figma "Event row"): photo, date and time, name, place and count.
class EventRow extends StatelessWidget {
  const EventRow({super.key, required this.event, required this.onTap});

  final Event event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final start = event.startTime.toLocal();
    final when = '${_days[start.weekday - 1]}, ${start.day} ${_months[start.month - 1]} · '
        '${twoDigits(start.hour)}:${twoDigits(start.minute)}';
    final going = event.isGoing ? 'You + ${event.goingCount - 1} going' : '${event.goingCount} going';
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: eventLine),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(width: 72, height: 72, child: EventCover(event: event, height: 72)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(when, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: eventBrand)),
                const SizedBox(height: 2),
                Text(event.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: eventInk)),
                const SizedBox(height: 2),
                Text('${event.location} · $going', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: eventInkSoft)),
              ]),
            ),
            const Icon(Icons.chevron_right, size: 24, color: eventInkSoft),
          ]),
        ),
      ),
    );
  }
}

class PlantTag extends StatelessWidget {
  const PlantTag({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(color: eventLilac, borderRadius: BorderRadius.circular(999)),
      child: Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: eventInk)),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: eventInkSoft),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 14, color: eventInkSoft))),
      ],
    );
  }
}

/// Grey blocks in the shape of an EventCard, shown while the list loads.
class EventCardSkeleton extends StatelessWidget {
  const EventCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget line(double width, double height) => Container(
          width: width,
          height: height,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(color: eventTint, borderRadius: BorderRadius.circular(height / 2)),
        );
    return Shimmer(child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: eventLine),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(height: 214, color: eventTint),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [line(96, 18), line(220, 22), line(160, 12), line(180, 12)],
            ),
          ),
        ],
      ),
    ));
  }
}