import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/di/injector.dart';
import '../../../push/domain/repositories/push_repository.dart';
import '../../../../app/start_location.dart';
import '../../../../app/theme/app_palette.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../design/ambient_background.dart';
import '../../../../design/primary_action_button.dart';
import '../../../settings/domain/repositories/settings_repository.dart';
import '../../domain/entities/account.dart';
import '../../domain/repositories/auth_repository.dart';

/// Sign in, or create an account. Shown on every launch until a verified
/// account is signed in — nothing else in the app is reachable before that.
class AuthPage extends StatefulWidget {
  AuthPage({
    super.key,
    AuthRepository? authRepository,
    SettingsRepository? settingsRepository,
    PushRepository? pushRepository,
  }) : authRepository = authRepository ?? sl<AuthRepository>(),
       settingsRepository = settingsRepository ?? sl<SettingsRepository>(),
       pushRepository = pushRepository ?? sl<PushRepository>();

  final AuthRepository authRepository;
  final SettingsRepository settingsRepository;
  final PushRepository pushRepository;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _displayName = TextEditingController();

  bool _registering = false;
  bool _showPassword = false;
  AccountRole _role = AccountRole.general;
  bool _busy = false;
  String? _error;
  String? _notice;
  String? _pendingVerificationEmail;

  Future<void> _resendVerification() async {
    final email = _pendingVerificationEmail;
    if (email == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await widget.authRepository.resendVerification(email: email);
    if (!mounted) return;
    setState(() {
      _busy = false;
      result.fold(
        (_) => _notice = 'A new link is on its way to $email. Open the newest one.',
        (failure) => _error = failure.message,
      );
    });
  }

  StreamSubscription<Account>? _signedInSubscription;

  @override
  void initState() {
    super.initState();
    // A verification link opens the app already signed in, with no
    // password typed on this screen — so the stream, not a form submit,
    // is what moves the user on.
    _signedInSubscription = widget.authRepository.signedInAccounts.listen(
      (_) => _completeSignIn(),
      onError: (Object _) {},
    );
  }

  @override
  void dispose() {
    _signedInSubscription?.cancel();
    _email.dispose();
    _password.dispose();
    _displayName.dispose();
    super.dispose();
  }

  /// A password sign-in reaches this twice: once from the form and once from
  /// the auth stream, which also reports password sign-ins. Only the first
  /// call should register the device and navigate.
  bool _completing = false;

  Future<void> _completeSignIn() async {
    if (_completing) return;
    _completing = true;
    unawaited(widget.pushRepository.registerDevice());
    final location = await startLocationAfterSignIn(widget.settingsRepository);
    if (mounted) context.go(location);
  }

  bool get _canSubmit {
    final emailOk = _email.text.trim().contains('@');
    final passwordOk = _password.text.length >= 8;
    final nameOk = !_registering || _displayName.text.trim().isNotEmpty;
    return emailOk && passwordOk && nameOk && !_busy;
  }

  void _toggleMode() {
    setState(() {
      _registering = !_registering;
      _error = null;
      _notice = null;
    });
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    final email = _email.text.trim();
    final password = _password.text;

    if (_registering) {
      final result = await widget.authRepository.register(
        email: email,
        password: password,
        displayName: _displayName.text.trim(),
        role: _role,
      );
      if (!mounted) return;
      result.fold(
        (_) => setState(() {
          _busy = false;
          _registering = false;
          _pendingVerificationEmail = email;
          _notice = 'Check $email for a verification link, then sign in.';
        }),
        (failure) => setState(() {
          _busy = false;
          _error = failure.message;
        }),
      );
      return;
    }

    final result = await widget.authRepository.signIn(
      email: email,
      password: password,
    );
    if (!mounted) return;
    await result.fold(
      (_) => _completeSignIn(),
      (failure) async {
        setState(() {
          _busy = false;
          _error = failure.message;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return AmbientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              const SizedBox(height: AppSpacing.xxl),
              Text(
                _registering ? 'Create your account' : 'Sign in',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xl),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'Email'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _password,
                obscureText: !_showPassword,
                decoration: InputDecoration(
                  labelText: 'Password (8+ characters)',
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Hide password' : 'Show password',
                    icon: Icon(
                      _showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (_registering) ...[
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _displayName,
                  decoration: const InputDecoration(labelText: 'Display name'),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.lg),
                SegmentedButton<AccountRole>(
                  segments: const [
                    ButtonSegment(
                      value: AccountRole.general,
                      label: Text('General user'),
                    ),
                    ButtonSegment(
                      value: AccountRole.host,
                      label: Text('Host'),
                    ),
                  ],
                  selected: {_role},
                  onSelectionChanged: (selection) =>
                      setState(() => _role = selection.first),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Hosts create community rooms. Your role is set now and '
                  "can't be changed later.",
                  style: textTheme.bodySmall?.copyWith(
                    color: palette.onSurfaceMuted,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(
                    _error!,
                    style: TextStyle(color: palette.violation),
                  ),
                ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text(
                    _notice!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: palette.onSurfaceMuted,
                    ),
                  ),
                ),
              PrimaryActionButton(
                label: _registering ? 'Create account' : 'Sign in',
                onPressed: _canSubmit ? _submit : null,
              ),
              if (_pendingVerificationEmail != null) ...[
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _busy ? null : _resendVerification,
                  child: const Text('Send a new verification link'),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: _busy ? null : _toggleMode,
                child: Text(
                  _registering
                      ? 'Already have an account? Sign in'
                      : 'New here? Create an account',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
