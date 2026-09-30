import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';

/// A `TextField` styled to match the rest of the "Liquid Glass" system —
/// frosted fill, hairline border, pill-adjacent large radius — rather
/// than Material's default filled/outlined look. Every text input in the
/// app should use this instead of a bare `TextField`, the same reasoning
/// as [PrimaryActionButton]/[SecondaryActionButton] existing at all: one
/// implementation, so input styling can't drift screen to screen.
class GlassTextField extends StatelessWidget {
  const GlassTextField({
    super.key,
    required this.controller,
    this.hintText,
    this.maxLength,
    this.keyboardType,
    this.textAlign = TextAlign.start,
    this.textCapitalization = TextCapitalization.none,
    this.style,
    this.inputFormatters,
    this.onChanged,
    this.showCounter = true,
  });

  final TextEditingController controller;
  final String? hintText;
  final int? maxLength;
  final TextInputType? keyboardType;
  final TextAlign textAlign;
  final TextCapitalization textCapitalization;
  final TextStyle? style;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final bool showCounter;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return TextField(
      controller: controller,
      maxLength: maxLength,
      keyboardType: keyboardType,
      textAlign: textAlign,
      textCapitalization: textCapitalization,
      style: style,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      cursorColor: palette.accent,
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(color: palette.onSurfaceFaint),
        filled: true,
        fillColor: palette.glassFill,
        counterText: showCounter ? null : '',
        counterStyle: TextStyle(color: palette.onSurfaceFaint),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
          borderSide: BorderSide(color: palette.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
          borderSide: BorderSide(color: palette.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(AppRadii.md)),
          borderSide: BorderSide(color: palette.accent.withValues(alpha: 0.6)),
        ),
      ),
    );
  }
}
