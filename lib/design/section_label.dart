import 'package:flutter/material.dart';

import '../app/theme/app_palette.dart';
import '../app/theme/app_typography.dart';

/// A small all-caps eyebrow label introducing a section ("YOUR FOCUS",
/// "SESSION HISTORY", "RECENT SESSIONS") — this app's substitute for a
/// card header, since sections aren't boxed (spec Part 4/15).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text.toUpperCase(), style: AppTypography.eyebrow(context.palette.onSurfaceFaint));
  }
}
