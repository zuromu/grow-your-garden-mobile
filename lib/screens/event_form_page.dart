import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/event.dart';
import '../services/event_service.dart';
import '../widgets/event_card.dart';
import '../theme/app_theme.dart';
import 'event_detail_page.dart';

/// Host an event (event == null) or Edit event. Pops with the saved Event.
class EventFormPage extends StatefulWidget {
  const EventFormPage({super.key, this.service, this.event});

  final EventService? service;
  final Event? event;

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  late final EventService _service = widget.service ?? EventService();
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.event?.name);
  late final _location = TextEditingController(text: widget.event?.location);
  late final _description = TextEditingController(text: widget.event?.description);
  late final _bring = TextEditingController(text: widget.event?.whatToBring);
  // Cover photo: a newly picked file, or "remove the one it has". Max 2 MB like the website.
  Uint8List? _coverBytes;
  bool _removeCover = false;
  String? _coverMessage;
  static const _maxCover = 2 * 1024 * 1024;

  late DateTime? _date = widget.event?.startTime.toLocal();
  late TimeOfDay? _start = widget.event == null ? null : TimeOfDay.fromDateTime(widget.event!.startTime.toLocal());
  late TimeOfDay? _end = widget.event?.endTime == null ? null : TimeOfDay.fromDateTime(widget.event!.endTime!.toLocal());
  late String? _plant = widget.event?.themePlant;
  String? _plantName;
  late Future<List<PlantChoice>> _plants = _service.getPlantChoices();

  // Hosting is 3 steps (0 Basics, 1 When, 2 Details). Editing shows everything on one page.
  int _step = 0;
  // Date errors show only after the user tried to go on (Next or Save), not on arrival
  bool _checkedWhen = false;
  static const _stepNames = ['Basics', 'When', 'Details'];
  bool _dirty = false;
  bool _sending = false;
  // Errors the server sent back, shown under the matching field
  Map<String, String> _serverErrors = {};

  bool get _editing => widget.event != null;
  bool _show(int step) => _editing || _step == step;
  bool get _lastStep => _editing || _step == _stepNames.length - 1;

  @override
  void dispose() {
    for (final c in [_name, _location, _description, _bring]) {
      c.dispose();
    }
    super.dispose();
  }

  DateTime? _combine(TimeOfDay? time) {
    if (_date == null || time == null) return null;
    return DateTime(_date!.year, _date!.month, _date!.day, time.hour, time.minute);
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  // The form only has hours and minutes, so ignore seconds when checking if the start changed
  bool _startChanged(DateTime start) {
    if (!_editing) return true;
    final old = widget.event!.startTime.toLocal();
    return DateTime(old.year, old.month, old.day, old.hour, old.minute) != start;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: _editing && _date != null && _date!.isBefore(now) ? _date! : now,
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() { _date = picked; _dirty = true; });
  }

  Future<void> _pickTime(bool start) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (start ? _start : _end) ?? const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
      } else {
        _end = picked;
      }
      _dirty = true;
    });
  }

  // The same rules as the website form, checked before sending
  String? _dateError() {
    final start = _combine(_start);
    if (_date == null) return 'Please pick a date.';
    if (start == null) return 'Please pick a start time.';
    if (_startChanged(start) && start.isBefore(DateTime.now())) {
      return 'This date and time has already passed. Please pick a later one.';
    }
    return _serverErrors['start_time'];
  }

  String? _endError() {
    final start = _combine(_start);
    final end = _combine(_end);
    if (start != null && end != null && !end.isAfter(start)) return 'The end time has to be after the start time.';
    return _serverErrors['end_time'];
  }

  Future<void> _submit() async {
    setState(() { _serverErrors = {}; _checkedWhen = true; });
    final formOk = _formKey.currentState!.validate();
    final dateOk = !_show(1) || (_dateError() == null && _endError() == null);
    if (!formOk || !dateOk) {
      setState(() {});
      return;
    }
    final start = _combine(_start)!;
    final event = Event(
      name: _name.text.trim(),
      description: _description.text.trim(),
      location: _location.text.trim(),
      whatToBring: _bring.text.trim(),
      // A new photo or a remove also clears an old photo link
      coverPhotoUrl: _coverBytes != null || _removeCover ? '' : widget.event?.coverPhotoUrl ?? '',
      themePlant: _plant,
      startTime: start.toUtc(),
      endTime: _combine(_end)?.toUtc(),
    );
    setState(() => _sending = true);
    try {
      final saved = _editing
          ? await _service.updateEvent(widget.event!.id!, event,
              sendStartTime: _startChanged(start), cover: _coverBytes, removeCover: _removeCover)
          : await _service.createEvent(event, cover: _coverBytes);
      if (!mounted) return;
      _dirty = false;
      Navigator.pop(context, saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      // Go back to the earliest step that has a server error
      final steps = error.fieldErrors.keys.map((key) => _fieldStep[key] ?? 2);
      setState(() {
        _sending = false;
        _serverErrors = error.fieldErrors;
        if (!_editing && steps.isNotEmpty) _step = steps.reduce((a, b) => a < b ? a : b);
      });
      // The fields of that step are built in the next frame, then show their errors
      WidgetsBinding.instance.addPostFrameCallback((_) => _formKey.currentState?.validate());
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave without saving?'),
        content: const Text('Your changes to this event will be lost.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep editing')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE65E68)),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    return leave == true;
  }

  InputDecoration _box(String label, {String? hint, String? helper, String? error}) => InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        errorText: error,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      );

  // Strict rules, the same limits as the server (name and location 255 characters)
  String? _nameError(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return 'Please give your event a name.';
    if (text.length < 3) return 'The name needs at least 3 letters.';
    if (text.length > 255) return 'Please keep the name under 255 characters.';
    return _serverErrors['name'];
  }

  String? _locationError(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return 'Please add a location.';
    if (text.length < 3) return 'The location needs at least 3 letters.';
    if (text.length > 255) return 'Please keep the location under 255 characters.';
    return _serverErrors['location'];
  }

  String? _descriptionError(String? v) {
    final text = v?.trim() ?? '';
    if (text.isEmpty) return 'Please tell people what the event is about.';
    if (text.length < 10) return 'Please write a bit more (at least 10 characters).';
    return _serverErrors['description'];
  }

  Future<void> _pickCover() async {
    // maxWidth and quality keep most phone photos well under 2 MB
    final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _dirty = true;
      if (bytes.length > _maxCover) {
        _coverMessage = 'That photo is too big. Please pick one under 2 MB.';
        return;
      }
      _coverMessage = null;
      _coverBytes = bytes;
      _removeCover = false;
    });
  }

  void _clearCover() => setState(() {
        _dirty = true;
        _coverBytes = null;
        _coverMessage = null;
        // Only the server's photo needs a remove, a newly picked one was never sent
        _removeCover = (widget.event?.coverUrl ?? '').isNotEmpty;
      });

  // The upload box from Figma (1256:13397): empty, chosen or error
  Widget _coverPicker() {
    // PWS can send http:// links, which phones and browsers block
    final oldUrl = (_removeCover ? '' : widget.event?.coverUrl ?? '').replaceFirst('http://', 'https://');
    final chosen = _coverBytes != null || oldUrl.isNotEmpty;
    final error = _coverMessage ?? _serverErrors['cover_upload'] ?? _serverErrors['cover_photo_url'];
    final Widget lead = chosen
        ? ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: _coverBytes != null
                ? Image.memory(_coverBytes!, width: 50, height: 50, fit: BoxFit.cover)
                : Image.network(oldUrl, width: 50, height: 50, fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox(width: 50, height: 50)),
          )
        : Container(
            width: 50,
            height: 50,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: const Icon(Icons.image_outlined, color: AppColors.ink),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Cover photo', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.ink)),
        const SizedBox(height: 6),
        Material(
          color: chosen ? Colors.white : AppColors.brandTint,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: error != null
                ? const BorderSide(color: AppColors.danger, width: 2)
                : chosen
                    ? const BorderSide(color: AppColors.line)
                    : const BorderSide(color: AppColors.brand, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _sending ? null : _pickCover,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  lead,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(chosen ? 'Cover photo added' : 'Add a cover photo',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                        const SizedBox(height: 2),
                        Text(
                          error ?? (chosen ? 'Tap to change it' : 'Optional. JPG, PNG or WebP, max 2 MB'),
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: error != null ? const Color(0xFFC9343F) : AppColors.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  if (chosen)
                    TextButton(
                      onPressed: _sending ? null : _clearCover,
                      style: TextButton.styleFrom(foregroundColor: const Color(0xFFC9343F)),
                      child: const Text('Remove', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // The step each server field belongs to, so a server error can take the user back to it
  static const _fieldStep = {
    'name': 0, 'theme_plant': 0, 'location': 0,
    'start_time': 1, 'end_time': 1,
    'cover_upload': 2,
  };

  // Checks only the fields on the current step (fields on other steps are not on screen)
  bool _stepIsValid() {
    final formOk = _formKey.currentState!.validate();
    if (_step == 1) _checkedWhen = true;
    final dateOk = _step != 1 || (_dateError() == null && _endError() == null);
    if (!formOk || !dateOk) setState(() {});
    return formOk && dateOk;
  }

  void _next() {
    setState(() => _serverErrors = {});
    if (!_stepIsValid()) return;
    FocusScope.of(context).unfocus();
    setState(() => _step++);
  }

  void _back() {
    FocusScope.of(context).unfocus();
    setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final dateError = _checkedWhen || _editing ? _dateError() : null;
    final endError = _checkedWhen || _editing ? _endError() : null;
    return PopScope(
      canPop: !_dirty && (_editing || _step == 0),
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        // The system back button goes one step back before it asks to leave
        if (!_editing && _step > 0) {
          _back();
          return;
        }
        if (await _confirmLeave() && context.mounted) {
          _dirty = false;
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: eventPage,
        appBar: AppBar(
          backgroundColor: eventPage,
          leading: IconButton(icon: const Icon(Icons.close), tooltip: 'Close', onPressed: () => Navigator.maybePop(context)),
          title: Text(_editing ? 'Edit event' : 'Host an event',
              style: const TextStyle(fontFamily: bodyFont, fontSize: 17, fontWeight: FontWeight.w800)),
        ),
        // The page shrinks above the keyboard, so the fields scroll into view
        // and the buttons stay visible above it.
        body: Column(
          children: [
            if (!_editing) _StepBar(names: _stepNames, current: _step),
            Expanded(
              child: Form(
                key: _formKey,
                // setState so PopScope knows right away that there are changes to lose
                onChanged: () {
                  if (!_dirty) setState(() => _dirty = true);
                },
                child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    if (_show(0)) ..._basics(),
                    if (_show(1)) ..._when(dateError, endError),
                    if (_show(2)) ..._details(),
                  ],
                ),
              ),
            ),
            _buttonBar(),
          ],
        ),
      ),
    );
  }

  List<Widget> _basics() => [
        TextFormField(
          controller: _name,
          textInputAction: TextInputAction.next,
          decoration: _box('Event name', hint: 'e.g. Community Seed Swap', helper: 'Keep it short, e.g. "Seed Swap".'),
          validator: _nameError,
        ),
        const SizedBox(height: 16),
        FutureBuilder<List<PlantChoice>>(
          future: _plants,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton.icon(
                onPressed: () => setState(() => _plants = _service.getPlantChoices()),
                icon: const Icon(Icons.refresh),
                label: const Text("Couldn't load the plant list. Tap to try again."),
              );
            }
            final plants = snapshot.data ?? [];
            return DropdownButtonFormField<String?>(
              // The dropdown would use the big serif title style by default
              style: const TextStyle(fontFamily: bodyFont, fontSize: 16, color: AppColors.ink),
              initialValue: plants.any((p) => p.slug == _plant) ? _plant : null,
              isExpanded: true,
              decoration: _box('Theme plant', helper: snapshot.hasData ? null : 'Loading plants...'),
              items: [
                const DropdownMenuItem(value: null, child: Text('No theme plant')),
                for (final p in plants) DropdownMenuItem(value: p.slug, child: Text(p.name)),
              ],
              onChanged: (value) => setState(() {
                _plant = value;
                _plantName = plants.where((p) => p.slug == value).firstOrNull?.name;
                _dirty = true;
              }),
            );
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _location,
          textInputAction: TextInputAction.done,
          decoration: _box('Location', hint: 'e.g. Menteng Urban Farm', helper: 'Where people should go.'),
          validator: _locationError,
        ),
      ];

  List<Widget> _when(String? dateError, String? endError) => [
        if (_editing) const SizedBox(height: 16),
        _PickerField(
          label: 'Date',
          icon: Icons.calendar_today_outlined,
          value: _date == null ? 'Pick a date' : longDate(_date!),
          error: dateError,
          onTap: _pickDate,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _PickerField(
                label: 'Start time',
                icon: Icons.schedule,
                value: _start == null ? '--:--' : '${_two(_start!.hour)}:${_two(_start!.minute)}',
                onTap: () => _pickTime(true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PickerField(
                label: 'End time (optional)',
                icon: Icons.schedule,
                value: _end == null ? '--:--' : '${_two(_end!.hour)}:${_two(_end!.minute)}',
                error: endError,
                onTap: () => _pickTime(false),
              ),
            ),
          ],
        ),
      ];

  List<Widget> _details() => [
        if (_editing) const SizedBox(height: 16),
        TextFormField(
          controller: _description,
          minLines: 4,
          maxLines: 8,
          keyboardType: TextInputType.multiline,
          decoration: _box('About this event', hint: 'Tell people what this event is about...'),
          validator: _descriptionError,
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _bring,
          minLines: 3,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          decoration: _box('What to bring (one per line)', hint: 'Seeds in labelled envelopes\nA reusable bag'),
        ),
        const SizedBox(height: 16),
        _coverPicker(),
        if (!_editing) ...[const SizedBox(height: 24), _preview()],
      ];

  // How the event will look in the list, updated as the host types
  Widget _preview() => ListenableBuilder(
        listenable: Listenable.merge([_name, _location]),
        builder: (context, _) {
          final event = Event(
            name: _name.text.trim().isEmpty ? 'Your event name' : _name.text.trim(),
            description: '',
            location: _location.text.trim().isEmpty ? 'Location' : _location.text.trim(),
            startTime: _combine(_start) ?? DateTime.now(),
            endTime: _combine(_end),
            themePlantName: _plantName,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Preview', style: TextStyle(fontFamily: titleFont, fontSize: 20, color: eventInk)),
              const SizedBox(height: 8),
              IgnorePointer(child: EventCard(event: event, onTap: () {})),
            ],
          );
        },
      );

  // Back + Next on the steps, Host event or Save changes on the last one
  Widget _buttonBar() {
    final label = _sending
        ? (_editing ? 'Saving...' : 'Hosting your event...')
        : _lastStep
            ? (_editing ? 'Save changes' : 'Host event')
            : 'Next';
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: eventLine))),
          child: Row(
            children: [
              if (!_editing && _step > 0) ...[
                OutlinedButton(
                  onPressed: _sending ? null : _back,
                  style: OutlinedButton.styleFrom(minimumSize: const Size(96, 48)),
                  child: const Text('Back'),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: FilledButton(
                  // Disabled while sending, so a double tap can't make two events
                  onPressed: _sending ? null : (_lastStep ? _submit : _next),
                  style: FilledButton.styleFrom(backgroundColor: eventBrand, minimumSize: const Size.fromHeight(48)),
                  child: Text(label),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "1 Basics - 2 When - 3 Details": where you are in the form.
class _StepBar extends StatelessWidget {
  const _StepBar({required this.names, required this.current});

  final List<String> names;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        children: [
          for (var i = 0; i < names.length; i++) ...[
            if (i > 0)
              Expanded(child: Container(height: 2, color: i <= current ? eventBrand : eventLine)),
            Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i <= current ? eventBrand : eventTint,
                  ),
                  child: i < current
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : Text('${i + 1}',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, color: i == current ? Colors.white : eventInkSoft)),
                ),
                const SizedBox(height: 4),
                Text(names[i],
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: i == current ? FontWeight.w800 : FontWeight.w600,
                        color: i == current ? eventInk : eventInkSoft)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A box that opens the date or time picker, with an error line under it like the text fields.
class _PickerField extends StatelessWidget {
  const _PickerField({required this.label, required this.icon, required this.value, required this.onTap, this.error});

  final String label;
  final IconData icon;
  final String value;
  final VoidCallback onTap;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: error,
          errorMaxLines: 2,
          filled: true,
          fillColor: Colors.white,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Text(value),
      ),
    );
  }
}