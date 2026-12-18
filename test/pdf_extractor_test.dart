import 'dart:ui' show Rect;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:resume_radar/services/pdf_extractor.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

void main() {
  test('extracts text from a PDF and rejects non-PDFs', () {
    final doc = PdfDocument();
    final page = doc.pages.add();
    final text = List.filled(12, 'Jane Doe, software engineer with ten years of experience in Dart and Flutter.').join(' ');
    page.graphics.drawString(text, PdfStandardFont(PdfFontFamily.helvetica, 10),
        bounds: const Rect.fromLTWH(0, 0, 480, 700));
    final bytes = Uint8List.fromList(doc.saveSync());
    doc.dispose();

    final out = PdfExtractor().extractText(bytes);
    expect(out, contains('Flutter'));
    expect(() => PdfExtractor().extractText(Uint8List.fromList([1, 2, 3, 4, 5, 6])),
        throwsA(isA<PdfValidationException>()));
  });
}
