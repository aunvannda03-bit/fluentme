import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

/// Extracts the text of a PDF on the phone, page by page.
/// Returns the text (capped) and the page count.
Future<(String, int)> extractPdfText(Uint8List bytes, {int maxChars = 60000}) async {
  await pdfrxFlutterInitialize();
  final doc = await PdfDocument.openData(Uint8List.fromList(bytes), sourceName: 'extract-${bytes.length}-${DateTime.now().microsecondsSinceEpoch}');
  try {
    final out = StringBuffer();
    for (final page in doc.pages) {
      if (out.length >= maxChars) break;
      final t = await page.loadText();
      final s = t?.fullText.trim() ?? '';
      if (s.isNotEmpty) out.writeln(s);
    }
    final text = out.toString();
    return (text.length > maxChars ? text.substring(0, maxChars) : text, doc.pages.length);
  } finally {
    await doc.dispose();
  }
}
