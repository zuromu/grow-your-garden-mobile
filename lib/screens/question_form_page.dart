import 'package:material_ui/material_ui.dart';

import '../widgets/auth_text_field.dart';
import '../widgets/circle_icon_button.dart';

import '../models/question.dart';
import '../services/community_service.dart';
import '../services/event_service.dart' show ApiException;
import '../theme/app_theme.dart';

/// The "Ask a question" form. Pops with the new Question when it is posted.
class QuestionFormPage extends StatefulWidget {
  const QuestionFormPage({super.key, required this.service, this.question});

  final CommunityService service;
  final Question? question; // null = asking, set = editing

  @override
  State<QuestionFormPage> createState() => _QuestionFormPageState();
}

class _QuestionFormPageState extends State<QuestionFormPage> {
  final _title = TextEditingController();
  final _body = TextEditingController();

  List<CommunityPlant> _plants = [];
  int? _plantId; // null means no plant
  bool _busy = false;
  // Messages shown under each field, keyed like the API: title, body, plant
  Map<String, String> _errors = {};
  String? _generalError;

  bool get _editing => widget.question != null;

  @override
  void initState() {
    super.initState();
    final q = widget.question;
    if (q != null) {
      _title.text = q.title;
      _body.text = q.body;
      _plantId = q.plantId;
    }
    _loadPlants();
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  // The plant is optional, so if loading fails the form still works without it
  Future<void> _loadPlants() async {
    try {
      final plants = await widget.service.getPlants();
      if (!mounted) return;
      setState(() => _plants = plants);
    } catch (_) {}
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final body = _body.text.trim();

    // Check the easy things here, so we don't send a request that will fail
    final errors = <String, String>{
      if (title.isEmpty) 'title': 'Give your question a title.',
      if (body.isEmpty) 'body': 'Add some detail so people can help.',
    };
    if (errors.isNotEmpty) {
      setState(() {
        _errors = errors;
        _generalError = null;
      });
      return;
    }

    setState(() {
      _busy = true;
      _errors = {};
      _generalError = null;
    });
    try {
      final question = _editing
          ? await widget.service.updateQuestion(
              widget.question!.id,
              title: title,
              body: body,
              plantId: _plantId,
            )
          : await widget.service.createQuestion(
              title: title,
              body: body,
              plantId: _plantId,
            );
      if (!mounted) return;
      Navigator.pop(context, question);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _errors = error.fieldErrors;
        // Show the general message only when no field explains the problem
        _generalError = error.fieldErrors.isEmpty ? error.message : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: 56,
        titleSpacing: 12,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: CircleIconButton(
            icon: Icons.close,
            tooltip: 'Close',
            onPressed: () => Navigator.maybePop(context),
          ),
        ),
        title: Text(
          _editing ? 'Edit question' : 'Ask a question',
          style: const TextStyle(fontFamily: bodyFont, fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
        children: [
          AuthTextField(
            label: 'Your question',
            controller: _title,
            enabled: !_busy,
            textInputAction: TextInputAction.next,
            hint: 'e.g. Why are my tomato leaves curling?',
            helper: 'Be specific. A clear question gets better answers.',
            errorText: _errors['title'],
          ),
          const SizedBox(height: 18),
          AuthTextField(
            label: 'Details',
            controller: _body,
            enabled: !_busy,
            minLines: 4,
            maxLines: 8,
            hint: 'Describe what is happening to your plant...',
            errorText: _errors['body'],
          ),
          const SizedBox(height: 18),
          const FieldLabel('Plant'),
          const SizedBox(height: 6),
          DropdownButtonFormField<int?>(
            // The dropdown would use the big serif title style by default
            style: const TextStyle(fontFamily: bodyFont, fontSize: 16, color: AppColors.ink),
            // Rebuild when the plants arrive, and only preselect a plant that exists
            key: ValueKey(_plants.length),
            initialValue: _plants.any((p) => p.id == _plantId)
                ? _plantId
                : null,
            onChanged: _busy
                ? null
                : (value) => setState(() => _plantId = value),
            decoration: kitInputDecoration(error: _errors['plant']),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('No plant tag', style: TextStyle(color: Color(0xFF9AACA2))),
              ),
              for (final plant in _plants)
                DropdownMenuItem<int?>(
                  value: plant.id,
                  child: Text(plant.name),
                ),
            ],
          ),
          if (_generalError != null) ...[
            const SizedBox(height: 16),
            Text(
              _generalError!,
              style: const TextStyle(fontSize: 14, color: Color(0xFFC9343F)),
            ),
          ],
        ],
      ),
      // Pinned bottom bar like the Figma (997:11022)
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.brand,
                minimumSize: const Size.fromHeight(52),
                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              child: Text(_busy
                  ? (_editing ? 'Saving...' : 'Posting...')
                  : (_editing ? 'Save changes' : 'Post question')),
            ),
          ),
        ),
      ),
    );
  }
}
