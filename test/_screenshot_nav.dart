// Throwaway visual-check harness — not part of the suite, deleted after use.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:untitled5/app/theme/app_theme.dart';
import 'package:untitled5/design/floating_pill_nav.dart';

Future<void> _shoot(
  WidgetTester tester,
  String path,
  ThemeData theme,
  int selected,
) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: Center(
          child: RepaintBoundary(
            key: key,
            child: Container(
              width: 380,
              padding: const EdgeInsets.symmetric(vertical: 24),
              color: theme.scaffoldBackgroundColor,
              child: FloatingPillNav(
                items: const [
                  FloatingPillNavItem(
                    icon: Icons.self_improvement_outlined,
                    label: 'Focus',
                  ),
                  FloatingPillNavItem(
                    icon: Icons.history_outlined,
                    label: 'History',
                  ),
                  FloatingPillNavItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                  ),
                ],
                selectedIndex: selected,
                onSelected: (_) {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 3);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;
  testWidgets('light 1', (tester) async {
    await _shoot(tester, 'build/nav_light.png', AppTheme.light(), 1);
  });
}
