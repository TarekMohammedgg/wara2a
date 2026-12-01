import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/app_settings.dart';
import '../repositories/open_router_oauth.dart';
import '../repositories/settings_repository.dart';

enum SettingsStatus { initial, loading, ready, failure }

enum OpenRouterConnectResult { connected, cancelled, failed }

class SettingsState extends Equatable {
  const SettingsState({
    this.status = SettingsStatus.initial,
    this.settings = const AppSettings(),
    this.errorMessage,
  });

  final SettingsStatus status;
  final AppSettings settings;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, settings, errorMessage];
}

class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit(this._repository, {OpenRouterOAuth? openRouterOAuth})
    : _openRouterOAuth = openRouterOAuth ?? OpenRouterOAuth(),
      super(const SettingsState());

  final SettingsRepository _repository;
  final OpenRouterOAuth _openRouterOAuth;

  Future<void> load() async {
    emit(
      SettingsState(status: SettingsStatus.loading, settings: state.settings),
    );
    try {
      final settings = await _repository.load();
      emit(SettingsState(status: SettingsStatus.ready, settings: settings));
    } catch (error) {
      emit(
        SettingsState(
          status: SettingsStatus.failure,
          settings: state.settings,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> setLocale(Locale locale) =>
      _persist(state.settings.copyWith(localeCode: locale.languageCode));

  Future<void> setThemeMode(ThemeMode themeMode) =>
      _persist(state.settings.copyWith(themeMode: themeMode));

  Future<void> setOpenRouterApiKey(String? apiKey) {
    final trimmed = apiKey?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return _persist(state.settings.copyWith(clearOpenRouterApiKey: true));
    }
    return _persist(state.settings.copyWith(openRouterApiKey: trimmed));
  }

  /// OAuth PKCE sign-in; the returned key goes through the same secure
  /// storage path as a pasted key.
  Future<OpenRouterConnectResult> connectOpenRouter() async {
    try {
      final key = await _openRouterOAuth.connect();
      await setOpenRouterApiKey(key);
      return state.status == SettingsStatus.failure
          ? OpenRouterConnectResult.failed
          : OpenRouterConnectResult.connected;
    } on PlatformException catch (error) {
      return error.code == 'CANCELED'
          ? OpenRouterConnectResult.cancelled
          : OpenRouterConnectResult.failed;
    } catch (_) {
      return OpenRouterConnectResult.failed;
    }
  }

  Future<void> disconnectOpenRouter() => setOpenRouterApiKey(null);

  Future<void> setCloudProcessingConsent(bool enabled) =>
      _persist(state.settings.copyWith(cloudProcessingConsent: enabled));

  Future<void> completeOnboarding() =>
      _persist(state.settings.copyWith(onboardingCompleted: true));

  Future<void> _persist(AppSettings settings) async {
    final previous = state.settings;
    emit(SettingsState(status: SettingsStatus.ready, settings: settings));
    try {
      await _repository.save(settings);
    } catch (error) {
      emit(
        SettingsState(
          status: SettingsStatus.failure,
          settings: previous,
          errorMessage: error.toString(),
        ),
      );
    }
  }
}
