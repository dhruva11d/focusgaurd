import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/fade_slide_in.dart';
import '../../../../design/primary_action_button.dart';
import '../../../../design/vuesax_icons.dart';
import '../../../settings/domain/repositories/settings_repository.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    this.image,
    required this.title,
    required this.body,
  });

  /// A builder rather than a raw [IconData] so a slide can use either a
  /// Material glyph or a [VuesaxIcons] asset (via `ImageIcon`) — both
  /// render through the same size/color `_SlideView` already applies.
  /// Only actually shown when [image] is `null` — it's the fallback for
  /// a slide that doesn't have its own doodle illustration.
  final Widget Function(double size, Color color) icon;

  /// A hand-drawn black-line-on-transparent doodle (matching
  /// `phone face down illustration.png`'s established style) replacing
  /// the icon-in-circle treatment entirely when set — these are
  /// illustrations, not glyphs, so they're shown at their own size/aspect
  /// rather than tinted and dropped into the same small circle.
  final String? image;
  final String title;
  final String body;
}

// `final`, not `const` — a per-slide icon builder closure isn't a
// constant expression, unlike the raw `IconData` this used to be.
final _slides = [
  _OnboardingSlide(
    icon: (size, color) =>
        Icon(Icons.screen_rotation_alt_outlined, size: size, color: color),
    image: 'assets/images/flip down.png',
    title: 'Place your phone face-down',
    body:
        'Start a focus session, then place your phone face-down and leave it — that\'s what arms monitoring.',
  ),
  _OnboardingSlide(
    icon: (size, color) =>
        Icon(Icons.notifications_active_outlined, size: size, color: color),
    image: 'assets/images/pickup.png',
    title: 'Pick it up, and we\'ll know',
    body:
        'If you pick up or turn over your phone during a session, FocusGuard sounds an alarm to bring you back.',
  ),
  _OnboardingSlide(
    icon: (size, color) => ImageIcon(
      const AssetImage(VuesaxIcons.callCalling),
      size: size,
      color: color,
    ),
    image: 'assets/images/vibrate.png',
    title: 'Calls always get through',
    body:
        'Answering or being on a call never triggers the alarm — you can always reach for your phone for that.',
  ),
];

/// First-launch introduction (spec §36 Phase 11: "onboarding"). Shown once
/// — gated by [SettingsRepository.getHasSeenOnboarding], checked in
/// `bootstrap.dart` before the first frame, not by a redirect inside this
/// page — so there's no flash of Home before onboarding appears.
///
/// [settingsRepository] defaults to the DI-registered singleton — same
/// constructor-injection-with-`sl`-fallback pattern as `SessionSetupPage`
/// and `SettingsPage`, for the same reason: tests inject fakes directly.
class OnboardingPage extends StatefulWidget {
  OnboardingPage({super.key, SettingsRepository? settingsRepository})
    : settingsRepository = settingsRepository ?? sl<SettingsRepository>();

  final SettingsRepository settingsRepository;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    HapticFeedback.lightImpact();
    await widget.settingsRepository.setHasSeenOnboarding(true);
    if (mounted) context.goNamed(AppRoutes.modeSelectionName);
  }

  @override
  Widget build(BuildContext context) {
    // Onboarding is always shown in the light theme, regardless of the
    // user's Appearance setting — it's the one place in the app that
    // deliberately doesn't follow dark mode (the generated illustrations/
    // icon badges here were designed against the light palette only).
    // `AppPalette.light()` directly, not `context.palette`: this `build`
    // method's own `palette` is read *before* the `Theme` override below
    // takes effect, so reading it from `context` here would still pick
    // up whatever theme the rest of the app is in. Everything nested
    // under the `Theme` below (including `_SlideView`'s own
    // `context.palette`) picks up the override correctly on its own.
    final palette = AppPalette.light();
    final isLastPage = _page == _slides.length - 1;

    return Theme(
      data: AppTheme.light(),
      child: AmbientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: TextButton(
                      onPressed: _finish,
                      child: const Text('Skip'),
                    ),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: _slides.length,
                    onPageChanged: (page) => setState(() => _page = page),
                    itemBuilder: (context, index) =>
                        _SlideView(slide: _slides[index]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _slides.length; i++)
                        AnimatedContainer(
                          duration: AppMotion.medium,
                          curve: AppMotion.mediumCurve,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: i == _page ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? palette.accent
                                : palette.hairline,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(AppRadii.pill),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    AppSpacing.xl,
                  ),
                  child: PrimaryActionButton(
                    label: isLastPage ? 'Get Started' : 'Next',
                    onPressed: isLastPage
                        ? _finish
                        : () => _controller.nextPage(
                            duration: AppMotion.medium,
                            curve: AppMotion.mediumCurve,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (slide.image != null)
            Image.asset(slide.image!, height: 200, fit: BoxFit.contain)
          else
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    palette.accent.withValues(alpha: 0.28),
                    palette.accent.withValues(alpha: 0.04),
                  ],
                ),
              ),
              child: slide.icon(64, palette.accent),
            ),
          const SizedBox(height: AppSpacing.xxl),
          // Each slide is a freshly-built subtree as the user swipes to
          // it (PageView.builder), so this entrance plays once per slide
          // rather than once for the whole page — the one moment on this
          // screen worth a deliberate "content has arrived" cue.
          FadeSlideIn(
            child: Column(
              children: [
                Text(
                  slide.title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  slide.body,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
