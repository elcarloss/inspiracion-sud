import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';
import '../storage/preferences_storage.dart';

/// Cubit que gestiona el modo de tema (sistema, claro u oscuro).
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(this._prefs) : super(_loadInitial(_prefs));

  final PreferencesStorage _prefs;

  static ThemeMode _loadInitial(PreferencesStorage prefs) {
    final stored = prefs.getString(AppConstants.themeModeKey);
    return ThemeMode.values.firstWhere(
      (m) => m.name == stored,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    emit(mode);
    await _prefs.setString(AppConstants.themeModeKey, mode.name);
  }

  Future<void> toggleTheme() async {
    final current = state;
    final next = switch (current) {
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.light,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark
            ? ThemeMode.light
            : ThemeMode.dark,
    };
    await setThemeMode(next);
  }
}

/// Helper para acceder fácilmente al SharedPreferences desde el Cubit.
typedef ThemeCubitFactory = ThemeCubit Function(SharedPreferences prefs);