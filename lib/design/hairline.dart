import 'package:flutter/material.dart';

import '../app/theme/app_palette.dart';

/// A single-pixel separator — the primary way this app divides content
/// without boxing it in a card (spec Part 4: "Thin separators" is listed
/// alongside typography and whitespace as the intended hierarchy tools).
class Hairline extends StatelessWidget {
  const Hairline({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 1, color: context.palette.hairline);
  }
}
