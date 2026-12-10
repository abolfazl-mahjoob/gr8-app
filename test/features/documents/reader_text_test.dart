import 'package:flutter_test/flutter_test.dart';
import 'package:gr8_app/features/documents/domain/document.dart';
import 'package:gr8_app/features/documents/domain/reader_text.dart';

void main() {
  test('Persian normalization is search-only and handles both digit sets', () {
    expect(normalizeReaderText(' كِتاب يک‌ ۱۲٣ '), 'کتاب یک 123');
    expect(normalizeReaderText('GR8\u00a0 محصول'), 'gr8 محصول');
  });

  test('matches preserve original word indices and remove duplicate hits', () {
    final words = [
      for (final text in ['مقدمه', 'مديريت', 'مَحصول', 'مديريت', 'مَحصول'])
        PageWord(text: text, box: PageBox(0, 0, 1, 1)),
    ];
    final hits = matchReaderPage(words, 'مدیریت محصول', 2, limit: 100);
    expect(hits.map((hit) => (hit.page, hit.first, hit.last)), [
      (2, 1, 2),
      (2, 3, 4),
    ]);
    expect(hits.first.preview, 'مديريت مَحصول');
    expect(matchReaderPage(words, 'محصول', 2, limit: 1).length, 1);
  });

  test('exact taps and bounded RTL gap dragging preserve word indices', () {
    final words = [
      PageWord(text: 'سلام', box: PageBox(0.52, 0.1, 0.7, 0.2)),
      PageWord(text: 'دنیا', box: PageBox(0.3, 0.1, 0.5, 0.2)),
    ];
    expect(readerWordAt(words, 0.6, 0.15, pageWidth: 600), 0);
    expect(readerWordAt(words, 0.515, 0.15, pageWidth: 600), isNull);
    expect(
      readerWordAt(words, 0.515, 0.15, pageWidth: 600, extend: true),
      0,
    );
    expect(
      readerWordAt(words, 0.515, 0.3, pageWidth: 600, extend: true),
      isNull,
    );
  });
}
