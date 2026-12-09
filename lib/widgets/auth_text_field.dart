import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A labelled text field for the login, register and profile forms.
/// Errors show as one plain sentence under the field with a red icon.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.errorText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.validator,
    this.onChanged,
    this.onSubmitted,
    this.minLines,
    this.maxLines = 1,
    this.enabled = true,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  // Error from the server, shown under the field. A validator error wins over it.
  final String? errorText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int? minLines;
  final int? maxLines;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          onChanged: onChanged,
          onFieldSubmitted: onSubmitted,
          validator: validator,
          minLines: minLines,
          maxLines: maxLines,
          enabled: enabled,
          style: const TextStyle(fontSize: 16, color: AppColors.ink),
          decoration: kitInputDecoration(hint: hint, helper: helper, error: errorText),
        ),
      ],
    );
  }
}

/// The bold label that sits above a field in the Figma kit (Nunito Bold 14/18).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(fontSize: 14, height: 18 / 14, fontWeight: FontWeight.w700, color: AppColors.ink));
}

/// Field look from the Figma kit: hint #9AACA2, helper SemiBold 12,
/// green 2px border while typing, red 2px border and #C9343F text on errors.
InputDecoration kitInputDecoration({String? hint, String? helper, String? error}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Color(0xFF9AACA2)),
    helperText: helper,
    helperMaxLines: 2,
    helperStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.inkSoft),
    errorText: error,
    errorMaxLines: 3,
    errorStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFC9343F)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    enabledBorder: border(AppColors.line, 1),
    focusedBorder: border(AppColors.brand, 2),
    errorBorder: border(AppColors.danger, 2),
    focusedErrorBorder: border(AppColors.danger, 2),
  );
}
