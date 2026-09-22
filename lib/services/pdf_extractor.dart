import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Direct port of the extraction/validation logic in `backend/routes/parse.py`,
/// running on-device via `syncfusion_flutter_pdf` instead of pypdf.
class PdfValidationException implements Exception {
  final String message;
  PdfValidationException(this.message);
  @override
  String toString() => message;
}

class PdfExtractor {
  static const maxBytes = 5 * 1024 * 1024; // 5 MB
  static const maxPages = 30;
  static const maxTextChars = 60000;
  static const minTextChars = 150;

  String extractText(Uint8List data) {
    if (data.isEmpty) {
      throw PdfValidationException('Uploaded file is empty.');
    }
    if (data.length > maxBytes) {
      throw PdfValidationException('PDF exceeds the 5 MB limit.');
    }
    if (data.length < 5 || data[0] != 0x25 /* % */ || data[1] != 0x50 /* P */ || data[2] != 0x44 /* D */ || data[3] != 0x46 /* F */ || data[4] != 0x2D /* - */) {
      throw PdfValidationException('That file is not a valid PDF.');
    }

    PdfDocument document;
    String text;
    try {
      document = PdfDocument(inputBytes: data);
    } catch (_) {
      throw PdfValidationException('Could not read that PDF. Please upload a text-based (non-scanned) resume.');
    }

    try {
      if (document.pages.count > maxPages) {
        throw PdfValidationException('That PDF has more than $maxPages pages — please upload a résumé.');
      }
      text = PdfTextExtractor(document).extractText();
    } catch (e) {
      if (e is PdfValidationException) rethrow;
      throw PdfValidationException('Could not read that PDF. Please upload a text-based (non-scanned) resume.');
    } finally {
      document.dispose();
    }

    text = text.trim();
    if (text.length > maxTextChars) text = text.substring(0, maxTextChars);

    if (text.length < minTextChars) {
      throw PdfValidationException(
        'This PDF has too little selectable text (it may be a scan). Please upload a text-based resume.',
      );
    }
    return text;
  }
}
