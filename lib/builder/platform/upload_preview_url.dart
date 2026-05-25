import 'dart:convert';
import 'dart:typed_data';

/// Creates a preview-safe URL for uploaded bytes.
///
/// Non-web targets fall back to a data URL so tests and desktop previews still
/// have a renderable path. Web overrides this with a Blob URL that can be
/// revoked when an upload is replaced or removed.
String createUploadPreviewUrl(Uint8List bytes, String mimeType) {
  return 'data:$mimeType;base64,${base64Encode(bytes)}';
}

void revokeUploadPreviewUrl(String url) {}
