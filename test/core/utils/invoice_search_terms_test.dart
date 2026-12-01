import 'package:flutter_test/flutter_test.dart';
import 'package:wara2a/core/utils/invoice_search_text_builder.dart';
import 'package:wara2a/core/utils/text_normalization.dart';

void main() {
  test('bilingual search terms become keywords and searchable text', () {
    final text = InvoiceSearchTextBuilder.build(
      merchant: 'CAIRO ELECTRONICS',
      items: const [InvoiceSearchItemInput(name: 'Samsung Charger 25W')],
      searchTerms: 'شاحن charger اكسسوارات موبايل',
    );

    expect(
      text.keywordText,
      contains(' ${TextNormalization.normalize('شاحن')} '),
    );
    expect(text.searchableText, contains('كلمات البحث: شاحن'));
  });
}
