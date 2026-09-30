import 'dart:ui' show SemanticsFlag;

import 'package:flutter_test/flutter_test.dart';

/// Whether the `DurationPicker` chip labelled [label] (e.g. "25 min",
/// "Custom") is currently the selected one. The chips are custom glass
/// widgets rather than Material `ChoiceChip`s, so selection is read from
/// the semantics they expose.
Future<bool> isDurationChipSelected(WidgetTester tester, String label) async {
  final handle = tester.ensureSemantics();
  try {
    await tester.pump();
    return tester
        .getSemantics(find.text(label))
        .hasFlag(SemanticsFlag.isSelected);
  } finally {
    handle.dispose();
  }
}
