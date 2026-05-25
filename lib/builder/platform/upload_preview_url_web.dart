// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;
import 'dart:typed_data';

String createUploadPreviewUrl(Uint8List bytes, String mimeType) {
  final blob = html.Blob([bytes], mimeType);
  return html.Url.createObjectUrlFromBlob(blob);
}

void revokeUploadPreviewUrl(String url) {
  if (url.startsWith('blob:')) {
    html.Url.revokeObjectUrl(url);
  }
}
