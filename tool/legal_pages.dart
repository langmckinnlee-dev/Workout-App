import 'dart:io';

import 'package:flutter_application_1/legal/legal_text.dart';

/// Writes the privacy policy and terms as web pages.
void main() {
  for (final doc in kLegalDocuments) {
    File('web/${doc.file}').writeAsStringSync(legalHtml(doc));
  }
}
