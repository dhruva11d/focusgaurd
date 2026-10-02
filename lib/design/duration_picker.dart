import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme/app_motion.dart';
import '../app/theme/app_palette.dart';
import '../app/theme/app_spacing.dart';

const List<int> _defaultPresets = [15, 25, 45, 60];
const int _customSentinelMinutes = -1;

/// A duration picker — preset pill chips plus a custom slider — used
/// identically (but, before this, inconsistently styled and duplicated
/// three times) by `SessionSetupPage`, `CreateRoomPage`, and Settings'
/// default-duration section. One implementation now, glass-styled to
/// match the rest of the app rather than bare Material `ChoiceChip`s.
///
/// Deliberately controlled/dumb about persistence: [onChanged] fires on
/// every selection (a preset tap, or a slider's `onChangeEnd`) and the
/// caller decides what to do with it — Settings persists immediately,
/// Session Setup/Create Room hold it locally until their own submit.
class DurationPicker extends StatefulWidget {
  const DurationPicker({
    super.key,
    required this.initialMinutes,
    required this.onChanged,
    this.presets = _defaultPresets,
  });

  final int initialMinutes;
  final List<int> presets;
  final ValueChanged<int> onChanged;

  @override
  State<DurationPicker> createState() => _DurationPickerState();
}

class _DurationPickerState extends State<DurationPicker> {
  late int _selectedMinutes = widget.initialMinutes;
  late bool _customSelected = !widget.presets.contains(widget.initialMinutes);

  int get _displayMinutes => _selectedMinutes <= 0 ? 30 : _selectedMinutes;

  @override
  void didUpdateWidget(DurationPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Follow a value pushed in from outside (e.g. a persisted default that
    // finishes loading after first build). The picker's own selections
    // round-trip through `onChanged` to an equal `initialMinutes`, so they
    // don't trigger this.
    if (widget.initialMinutes != oldWidget.initialMinutes &&
        widget.initialMinutes != _displayMinutes) {
      _selectedMinutes = widget.initialMinutes;
      _customSelected = !widget.presets.contains(widget.initialMinutes);
    }
  }

  void _selectPreset(int minutes) {
    HapticFeedback.selectionClick();
    setState(() {
      _customSelected = false;
      _selectedMinutes = minutes;
    });
    widget.onChanged(minutes);
  }

  void _selectCustom() {
    HapticFeedback.selectionClick();
    setState(() {
      _customSelected = true;
      if (widget.presets.contains(_selectedMinutes))
        _selectedMinutes = _customSentinelMinutes;
    });
    widget.onChanged(_displayMinutes);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final minutes in widget.presets)
              _DurationChip(
                label: '$minutes min',
                selected: !_customSelected && _selectedMinutes == minutes,
                onTap: () => _selectPreset(minutes),
              ),
            _DurationChip(
              label: 'Custom',
              selected: _customSelected,
              onTap: _selectCustom,
            ),
          ],
        ),
        AnimatedSize(
          duration: AppMotion.medium,
          curve: AppMotion.mediumCurve,
          child: _customSelected
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.lg),
                  child: Column(
                    children: [
                      Text(
                        '$_displayMinutes min',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: palette.accent,
                          inactiveTrackColor: palette.hairline,
                          thumbColor: palette.accent,
                          overlayColor: palette.accent.withValues(alpha: 0.15),
                        ),
                        child: Slider(
                          min: 1,
                          max: 180,
                          divisions: 179,
                          value: _displayMinutes.toDouble(),
                          onChanged: (value) =>
                              setState(() => _selectedMinutes = value.round()),
                          onChangeEnd: (value) =>
                              widget.onChanged(value.round()),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _DurationChip extends StatelessWidget {
  const _DurationChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  static const _chipAsset = 'assets/images/chip main.png';

  /// The pill's straight middle section in the source artwork
  /// (1691×930px) — the only region `Image.centerSlice`'s nine-patch
  /// stretch is allowed to grow, so the rounded chrome end-caps stay
  /// fixed size as the chip widens to fit each label instead of
  /// warping into an oval.
  static const _centerSlice = Rect.fromLTRB(465, 0, 1226, 930);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = selected ? palette.accent : palette.onSurfaceMuted;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.fastCurve,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadii.pill),
            ),
            color: selected ? palette.accent.withValues(alpha: 0.16) : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Image.asset(
                  _chipAsset,
                  fit: BoxFit.fill,
                  centerSlice: _centerSlice,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 10,
                ),
                child: Text(
                  label,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
