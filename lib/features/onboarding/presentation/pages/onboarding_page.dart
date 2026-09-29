import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../../app/router/app_routes.dart';
import '../../../settings/domain/repositories/settings_repository.dart';

class _OnboardingSlide {
  const _OnboardingSlide({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;
}

const _slides = [
  _OnboardingSlide(
    icon: Icons.screen_rotation_alt_outlined,
    title: 'Place your phone face-down',
    body: 'Start a focus session, then place your phone face-down and leave it — that\'s what arms monitoring.',
  ),
  _OnboardingSlide(
    icon: Icons.notifications_active_outlined,
    title: 'Pick it up, and we\'ll know',
    body: 'If you pick up or turn over your phone during a session, FocusGuard sounds an alarm to bring you back.',
  ),
  _OnboardingSlide(
    icon: Icons.phone_in_talk_outlined,
    title: 'Calls always get through',
    body: 'Answering or being on a call never triggers the alarm — you can always reach for your phone for that.',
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
    final isLastPage = _page == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: TextButton(onPressed: _finish, child: const Text('Skip')),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) => _SlideView(slide: _slides[index]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 20 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: FilledButton(
                onPressed: isLastPage
                    ? _finish
                    : () => _controller.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut),
                child: Text(isLastPage ? 'Get Started' : 'Next'),
              ),
            ),
          ],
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(slide.icon, size: 96, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 32),
          Text(slide.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text(
            slide.body,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.outline),
          ),
        ],
      ),
    );
  }
}
