import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

class AppSettings extends Equatable {
  const AppSettings({
    this.localeCode = 'ar',
    this.themeMode = ThemeMode.light,
    this.lastSelectedCaptureSource,
    this.openRouterApiKey,
    this.onboardingCompleted = false,
    this.reminderDays = defaultReminderDays,
  });

  static const defaultReminderDays = 30;
  static const reminderDayOptions = [7, 14, 30, 60];

  final String localeCode;
  final ThemeMode themeMode;
  final String? lastSelectedCaptureSource;

  /// User-provided OpenRouter API key for cloud extraction and indexing.
  final String? openRouterApiKey;
  final bool onboardingCompleted;

  /// How many days before a warranty ends to remind the user.
  final int reminderDays;

  AppSettings copyWith({
    String? localeCode,
    ThemeMode? themeMode,
    String? lastSelectedCaptureSource,
    String? openRouterApiKey,
    bool clearOpenRouterApiKey = false,
    bool? onboardingCompleted,
    int? reminderDays,
  }) {
    return AppSettings(
      localeCode: localeCode ?? this.localeCode,
      themeMode: themeMode ?? this.themeMode,
      lastSelectedCaptureSource:
          lastSelectedCaptureSource ?? this.lastSelectedCaptureSource,
      openRouterApiKey: clearOpenRouterApiKey
          ? null
          : (openRouterApiKey ?? this.openRouterApiKey),
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      reminderDays: reminderDays ?? this.reminderDays,
    );
  }

  @override
  List<Object?> get props => [
    localeCode,
    themeMode,
    lastSelectedCaptureSource,
    openRouterApiKey,
    onboardingCompleted,
    reminderDays,
  ];
}
