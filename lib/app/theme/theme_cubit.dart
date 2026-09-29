import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/settings/domain/repositories/settings_repository.dart';

/// Owns the app's [ThemeMode].
///
/// Persisted via [SettingsRepository] (Phase 9) — exactly the "gains a
/// repository write behind it" upgrade this class's Phase 1 doc comment
/// predicted, with the public API (`setThemeMode`) unchanged.
///
/// The persisted value loads asynchronously after construction, so the
/// very first frame(s) render [ThemeMode.system] (the constructor's
/// initial state) even if the user previously chose otherwise — a brief,
/// known flash rather than blocking app startup on a platform-channel
/// round trip. Not worth engineering around for this project's scale.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._settingsRepository) : super(ThemeMode.system) {
    unawaited(_loadPersisted());
  }

  final SettingsRepository _settingsRepository;

  Future<void> _loadPersisted() async {
    final persisted = await _settingsRepository.getThemeMode();
    if (persisted != null && !isClosed) emit(persisted);
  }

  void setThemeMode(ThemeMode mode) {
    emit(mode);
    unawaited(_settingsRepository.setThemeMode(mode));
  }
}
