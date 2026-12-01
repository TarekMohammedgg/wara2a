import 'package:flutter/foundation.dart';

import '../../core/utils/invoice_formatting.dart';
import '../invoice_details/models/invoice.dart';

/// App-wide live list behind the notifications bell. A plain holder because
/// Provider refuses to expose a Listenable directly.
final class WarrantyAlerts {
  final alerts = ValueNotifier<List<WarrantyAlert>>(const []);
}

/// How long an expired warranty stays in the bell.
const expiredAlertDays = 30;

/// An invoice whose warranty ends soon or ended recently.
class WarrantyAlert {
  const WarrantyAlert({required this.invoice, required this.daysLeft});

  final Invoice invoice;

  /// Whole days from today to the end date; negative once expired.
  final int daysLeft;

  bool get expired => daysLeft < 0;
}

/// Warranty end dates are stored as UTC midnight of a calendar day.
DateTime _endDay(DateTime end) => DateTime(end.year, end.month, end.day);

/// Alerts for the in-app bell: ending within [leadDays] or expired within the
/// last 30 days, soonest first.
List<WarrantyAlert> warrantyAlerts(
  Iterable<Invoice> invoices,
  DateTime now, {
  required int leadDays,
}) {
  final alerts = <WarrantyAlert>[];
  for (final invoice in invoices) {
    final end = invoice.warrantyEndDate;
    if (end == null) continue;
    final daysLeft = warrantyDaysLeft(end, now: now);
    if (daysLeft <= leadDays && daysLeft >= -expiredAlertDays) {
      alerts.add(WarrantyAlert(invoice: invoice, daysLeft: daysLeft));
    }
  }
  alerts.sort((a, b) => a.daysLeft.compareTo(b.daysLeft));
  return alerts;
}

/// When to post the system reminder for a warranty ending on [end]:
/// [leadDays] before at 10:00, or 3 days before if that already passed.
/// Null when both are in the past.
DateTime? warrantyReminderTime(
  DateTime end,
  DateTime now, {
  required int leadDays,
}) {
  final endDay = _endDay(end);
  for (final daysBefore in [leadDays, 3]) {
    final day = endDay.subtract(Duration(days: daysBefore));
    final at = DateTime(day.year, day.month, day.day, 10);
    if (at.isAfter(now)) return at;
  }
  return null;
}
