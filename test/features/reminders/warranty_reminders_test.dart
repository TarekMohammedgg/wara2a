import 'package:flutter_test/flutter_test.dart';
import 'package:wara2a/features/invoice_details/models/invoice.dart';
import 'package:wara2a/features/reminders/warranty_reminders.dart';
import 'package:wara2a/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

void main() {
  final now = DateTime(2026, 12, 1, 15);

  test('reminds 30 days before at 10:00, then 3 days before', () {
    expect(
      warrantyReminderTime(DateTime.utc(2027, 11, 28), now, leadDays: 30),
      DateTime(2027, 10, 29, 10),
    );
    expect(
      warrantyReminderTime(DateTime.utc(2027, 11, 28), now, leadDays: 7),
      DateTime(2027, 11, 21, 10),
    );
    expect(
      warrantyReminderTime(DateTime.utc(2026, 12, 20), now, leadDays: 30),
      DateTime(2026, 12, 17, 10),
    );
    expect(
      warrantyReminderTime(DateTime.utc(2026, 12, 3), now, leadDays: 30),
      isNull,
    );
  });

  test('bell lists warranties ending or ended within 30 days', () {
    final alerts = warrantyAlerts(
      [
        _invoice(1, DateTime.utc(2027, 11, 28)),
        _invoice(2, DateTime.utc(2026, 12, 11)),
        _invoice(3, DateTime.utc(2026, 11, 21)),
        _invoice(4, DateTime.utc(2026, 9, 1)),
        _invoice(5, null),
      ],
      now,
      leadDays: 30,
    );

    expect(alerts.map((alert) => alert.invoice.id), [3, 2]);
    expect(alerts.first.expired, isTrue);
    expect(alerts.first.daysLeft, -10);
    expect(alerts.last.daysLeft, 10);

    final soon = warrantyAlerts(
      [
        _invoice(2, DateTime.utc(2026, 12, 11)),
        _invoice(6, DateTime.utc(2026, 12, 5)),
      ],
      now,
      leadDays: 7,
    );
    expect(soon.map((alert) => alert.invoice.id), [6]);
  });

  test('status text uses Arabic plural forms', () {
    final ar = AppLocalizations(const Locale('ar'));
    expect(ar.warrantyAlertStatus(10), 'الضمان ينتهي خلال 10 أيام');
    expect(ar.warrantyAlertStatus(2), 'الضمان ينتهي خلال يومين');
    expect(ar.warrantyAlertStatus(-15), 'الضمان انتهى منذ 15 يوم');
    expect(ar.warrantyAlertStatus(0), 'الضمان ينتهي اليوم');
    expect(
      AppLocalizations(const Locale('en')).warrantyAlertStatus(1),
      'Warranty ends in 1 day',
    );
  });
}

Invoice _invoice(int id, DateTime? warrantyEnd) {
  final at = DateTime.utc(2026, 1, 1);
  return Invoice(
    id: id,
    warrantyEndDate: warrantyEnd,
    searchableText: '',
    keywordText: '',
    imagePath: 'x.jpg',
    sourceType: InvoiceSourceType.gallery,
    searchTextSchemaVersion: 4,
    createdAt: at,
    updatedAt: at,
    reviewedAt: at,
    items: const [],
  );
}
