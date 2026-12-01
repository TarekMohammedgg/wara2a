import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:wara2a/core/utils/invoice_formatting.dart';
import 'package:wara2a/l10n/app_localizations.dart';

void main() {
  group('formatQuantity', () {
    test('strips trailing .0 from whole numbers', () {
      expect(formatQuantity(1.0), '1');
      expect(formatQuantity(2.0), '2');
      expect(formatQuantity(10.0), '10');
      expect(formatQuantity(0.0), '0');
      expect(formatQuantity(-0.0), '0');
    });

    test('preserves fractional quantities', () {
      expect(formatQuantity(1.5), '1.5');
      expect(formatQuantity(0.5), '0.5');
      expect(formatQuantity(2.25), '2.25');
    });
  });

  group('warrantyDaysLeft', () {
    test('computes whole days between today and future end date', () {
      final now = DateTime(2026, 12, 1, 14, 59);
      final end = DateTime.utc(2027, 11, 28);
      expect(warrantyDaysLeft(end, now: now), 362);
    });

    test('returns zero when end date is today regardless of time', () {
      final now = DateTime(2026, 12, 1, 23, 59);
      final end = DateTime.utc(2026, 12, 1);
      expect(warrantyDaysLeft(end, now: now), 0);
    });

    test('returns negative days when warranty has expired', () {
      final now = DateTime(2026, 12, 2, 8);
      final end = DateTime.utc(2026, 12, 1);
      expect(warrantyDaysLeft(end, now: now), -1);
    });
  });

  group('AppLocalizations.searchMatches', () {
    test('formats Arabic plural forms accurately', () {
      final ar = AppLocalizations(const Locale('ar'));
      expect(ar.searchMatches(0), 'لا نتائج');
      expect(ar.searchMatches(1), 'نتيجة واحدة');
      expect(ar.searchMatches(2), 'نتيجتان');
      expect(ar.searchMatches(3), '3 نتائج');
      expect(ar.searchMatches(10), '10 نتائج');
      expect(ar.searchMatches(11), '11 نتيجة');
      expect(ar.searchMatches(15), '15 نتيجة');
    });

    test('formats English singular and plural forms accurately', () {
      final en = AppLocalizations(const Locale('en'));
      expect(en.searchMatches(0), '0 results');
      expect(en.searchMatches(1), '1 result');
      expect(en.searchMatches(2), '2 results');
    });
  });
}
