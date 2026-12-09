// lib/features/achievements/goal_form_screen.dart
// Dipakai untuk "New goal" DAN "Edit goal" (frame Figma-nya sama, beda data awal).
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'achievements_widgets.dart';

const _danger = Color(0xFFE65E68); // color-border-danger / color-bg-danger

class GoalDraft {
  final String name, plant, why;
  final int target;
  final DateTime? deadline;
  const GoalDraft({required this.name, required this.plant, required this.target, this.deadline, this.why = ''});

  String get subtitle => '$plant · ${deadline == null ? 'no deadline' : 'by ${fmtShort(deadline!)}'}';
}

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _mons = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
String fmtShort(DateTime d) => '${_days[d.weekday - 1]}, ${d.day} ${_mons[d.month - 1]}';
String fmtFull(DateTime d) => '${fmtShort(d)} ${d.year}';

class GoalFormScreen extends StatefulWidget {
  final List<String> plants;
  final GoalDraft? initial;      // null = New goal
  final int loggedCount;         // untuk validasi saat edit
  /// Dipanggil saat valid. Boleh async (tampilkan loading di tombol). Lempar error untuk gagal.
  final Future<void> Function(GoalDraft draft)? onSubmit;
  const GoalFormScreen({super.key, required this.plants, this.initial, this.loggedCount = 0, this.onSubmit});
  bool get isEdit => initial != null;
  @override
  State<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends State<GoalFormScreen> {
  late final name = TextEditingController(text: widget.initial?.name);
  late final target = TextEditingController(text: widget.initial?.target.toString());
  late final why = TextEditingController(text: widget.initial?.why);
  late String? plant = widget.initial?.plant;
  late DateTime? deadline = widget.initial?.deadline;
  String? nameErr, plantErr, targetErr, dateErr;
  bool saving = false;

  bool _validate() {
    final today = DateTime.now();
    final t = int.tryParse(target.text.trim());
    nameErr = name.text.trim().isEmpty ? 'Please give your goal a name.' : null;
    plantErr = plant == null ? 'Please choose a plant.' : null;
    targetErr = (t == null || t < 1 || t > 1000)
        ? 'Please enter a number from 1 to 1000.'
        : (widget.isEdit && t < widget.loggedCount)
            ? "You've already logged ${widget.loggedCount}, so the goal can't be lower than that."
            : null;
    dateErr = (deadline != null && deadline!.isBefore(DateTime(today.year, today.month, today.day)))
        ? 'Please pick today or a later date.'
        : null;
    setState(() {});
    return [nameErr, plantErr, targetErr, dateErr].every((e) => e == null);
  }

  Future<void> _submit() async {
    if (saving || !_validate()) return;
    final d = GoalDraft(
        name: name.text.trim(), plant: plant!, target: int.parse(target.text.trim()),
        deadline: deadline, why: why.text.trim());
    setState(() => saving = true);
    try {
      await widget.onSubmit?.call(d);
      if (mounted) Navigator.pop(context, d);
    } catch (_) {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _pickPlant() async {
    final p = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.scrim,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 10),
          Container(width: 36, height: 4,
              decoration: BoxDecoration(color: AppColors.borderSubtle, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 8),
          for (final p in widget.plants)
            ListTile(title: Text(p, style: AppText.label), onTap: () => Navigator.pop(c, p)),
        ]),
      ),
    );
    if (p != null) setState(() { plant = p; plantErr = null; });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context, initialDate: deadline ?? now, firstDate: DateTime(now.year - 1), lastDate: DateTime(now.year + 5));
    if (d != null) setState(() { deadline = d; dateErr = null; });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(children: [
                RoundIconButton(Icons.close, onTap: () => Navigator.maybePop(context)),
                const SizedBox(width: 12),
                Text(widget.isEdit ? 'Edit goal' : 'New goal', style: AppText.title),
              ]),
            ),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                _Field('Goal', error: nameErr, child: _textBox(name, 'e.g. Harvest 5 tomatoes', nameErr != null,
                    onChanged: (_) => setState(() => nameErr = null))),
                const SizedBox(height: 18),
                _Field('Plant', error: plantErr,
                    child: _selectBox(Icons.eco_outlined, plant, 'Choose a plant...', Icons.expand_more, _pickPlant, plantErr != null)),
                const SizedBox(height: 18),
                _Field('How many times?', error: targetErr, hint: 'A number from 1 to 1000.',
                    child: _textBox(target, 'e.g. 5', targetErr != null,
                        keyboard: TextInputType.number, onChanged: (_) => setState(() => targetErr = null))),
                const SizedBox(height: 18),
                _Field('Finish by (optional)', error: dateErr,
                    child: _selectBox(Icons.calendar_today_outlined, deadline == null ? null : fmtFull(deadline!),
                        'Pick a date', Icons.expand_more, _pickDate, dateErr != null)),
                const SizedBox(height: 18),
                _Field('Why this goal? (optional)',
                    child: _textBox(why, 'A little note to future you.', false, lines: 3)),
              ]),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(color: AppColors.surface, border: Border(top: BorderSide(color: AppColors.borderSubtle))),
              child: Row(children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: TextButton(
                      onPressed: saving ? null : _submit,
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.brandStrong,
                        disabledBackgroundColor: AppColors.brandStrong.withValues(alpha: 0.6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                      ),
                      child: saving
                          ? const SizedBox(width: 22, height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : Text(widget.isEdit ? 'Save changes' : 'Start goal',
                              style: AppText.button.copyWith(color: Colors.white)),
                    ),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      );

  BoxDecoration _box(bool err) => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: err ? _danger : AppColors.borderSubtle, width: err ? 2 : 1),
      );

  Widget _textBox(TextEditingController c, String hint, bool err,
          {TextInputType? keyboard, int lines = 1, ValueChanged<String>? onChanged}) =>
      Container(
        decoration: _box(err),
        child: TextField(
          controller: c,
          keyboardType: keyboard,
          minLines: lines,
          maxLines: lines,
          onChanged: onChanged,
          style: AppText.bodyLg.copyWith(color: AppColors.textPrimary),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: hint,
            hintStyle: AppText.bodyLg.copyWith(color: AppColors.textMuted),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      );

  Widget _selectBox(IconData lead, String? value, String hint, IconData trail, VoidCallback onTap, bool err) =>
      InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: _box(err),
          child: Row(children: [
            Icon(lead, size: 24, color: AppColors.textPrimary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(value ?? hint,
                  style: AppText.bodyLg.copyWith(color: value == null ? AppColors.textMuted : AppColors.textPrimary)),
            ),
            Icon(trail, size: 24, color: AppColors.textPrimary),
          ]),
        ),
      );
}

class _Field extends StatelessWidget {
  final String label;
  final Widget child;
  final String? error, hint;
  const _Field(this.label, {required this.child, this.error, this.hint});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: AppText.label),
        const SizedBox(height: 6),
        child,
        if (error != null) ...[
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 16, height: 16, margin: const EdgeInsets.only(top: 1),
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: _danger, shape: BoxShape.circle),
              child: Text('!', style: AppText.caption.copyWith(color: Colors.white, height: 1)),
            ),
            const SizedBox(width: 6),
            Expanded(child: Text(error!, style: AppText.caption.copyWith(color: AppColors.textDanger))),
          ]),
        ] else if (hint != null) ...[
          const SizedBox(height: 6),
          Text(hint!, style: AppText.caption),
        ],
      ]);
}
