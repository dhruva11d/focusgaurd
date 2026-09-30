import 'package:flutter/material.dart';

/// A section heading ("Recent sessions", "Participants") — sentence
/// case, normal title weight, not a small tracked-out all-caps eyebrow.
/// Uppercase micro-labels are a common "generated UI" tell; a proper
/// heading in the existing type scale does the same job (introducing a
/// section without a boxed card header) without reading as decoration.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.titleMedium);
  }
}
