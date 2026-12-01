import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../invoice_details/models/invoice.dart';
import 'warranty_reminders.dart';

/// Localized notification text, resolved by the caller.
typedef WarrantyReminderText = ({
  String channelName,
  String title,
  String Function(Invoice) body,
});

/// Posts one system notification per warranty: the chosen days before it ends
/// (or 3 days before when added late). Inexact alarms, so no exact-alarm
/// permission; the plugin's boot receiver restores them after a reboot.
class WarrantyReminderScheduler {
  WarrantyReminderScheduler({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _channelId = 'warranty_reminders';

  /// Most devices cap pending alarms per app; keep well under that.
  static const _maxScheduled = 50;

  final FlutterLocalNotificationsPlugin _plugin;
  final _taps = StreamController<int>.broadcast();
  bool _ready = false;

  /// Invoice ids from tapped reminders.
  Stream<int> get taps => _taps.stream;

  /// Returns the invoice id when a reminder tap launched the app.
  Future<int?> initialize() async {
    tz_data.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(
          '@mipmap/ic_launcher_monochrome',
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = int.tryParse(response.payload ?? '');
        if (id != null) _taps.add(id);
      },
    );
    _ready = true;
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp != true) return null;
    return int.tryParse(launch!.notificationResponse?.payload ?? '');
  }

  /// Android 13+ runtime permission; a no-op when already decided.
  Future<void> requestPermission() async {
    if (!_ready) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  /// Replaces every pending reminder with the current invoice set, so edits,
  /// deletes and new invoices all converge here.
  Future<void> sync(
    Iterable<Invoice> invoices,
    WarrantyReminderText text, {
    required int leadDays,
    DateTime? now,
  }) async {
    if (!_ready) return;
    final at = now ?? DateTime.now();
    final due = [
      for (final invoice in invoices)
        if (invoice.warrantyEndDate case final end?)
          if (warrantyReminderTime(end, at, leadDays: leadDays)
              case final time?)
            (invoice: invoice, at: time),
    ]..sort((a, b) => a.at.compareTo(b.at));
    try {
      await _plugin.cancelAllPendingNotifications();
      for (final reminder in due.take(_maxScheduled)) {
        await _plugin.zonedSchedule(
          id: reminder.invoice.id,
          title: text.title,
          body: text.body(reminder.invoice),
          payload: '${reminder.invoice.id}',
          // A UTC instant of the local 10:00 avoids needing the device's
          // IANA zone name.
          scheduledDate: tz.TZDateTime.from(reminder.at.toUtc(), tz.UTC),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              text.channelName,
              importance: Importance.defaultImportance,
            ),
          ),
        );
      }
    } on Object catch (error) {
      // Reminders are best-effort; never break the app over them.
      debugPrint('Warranty reminder sync failed: $error');
    }
  }
}
