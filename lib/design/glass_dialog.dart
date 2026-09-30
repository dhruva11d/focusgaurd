import 'package:flutter/material.dart';

import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';
import 'glass_surface.dart';

/// A confirmation dialog styled as a floating glass surface rather than
/// Flutter's default [AlertDialog] card — the design doc is explicit that
/// a modal should read as "a physical glass surface appearing above the
/// current screen," not a different application's UI dropped on top.
///
/// The destructive/confirm action is a plain text button colored with
/// [destructive]'s semantic tint, never a solid red button — the doc's
/// "text + position + semantic color, not color alone" guidance.
class GlassDialog extends StatelessWidget {
  const GlassDialog({
    super.key,
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    this.destructive = true,
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final bool destructive;

  /// Shows the dialog with the doc-specified soft dark scrim
  /// (`rgba(10,15,25,0.3–0.5)`, never opaque black) and returns whether
  /// the confirm action was chosen.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String cancelLabel,
    required String confirmLabel,
    bool destructive = true,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x730A0F19),
      builder: (_) => GlassDialog(
        title: title,
        message: message,
        cancelLabel: cancelLabel,
        confirmLabel: confirmLabel,
        destructive: destructive,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xxl,
      ),
      child: GlassSurface(
        borderRadius: const BorderRadius.all(Radius.circular(30)),
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: palette.onSurfaceMuted),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(cancelLabel),
                ),
                const SizedBox(width: AppSpacing.md),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(
                    confirmLabel,
                    style: TextStyle(
                      color: destructive ? palette.violation : palette.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
