import 'dart:typed_data';

class UploadedAsset {
  final String mediaId;
  final String originalName;
  final String exportPath;
  final String previewPath;
  final Uint8List bytes;

  const UploadedAsset({
    required this.mediaId,
    required this.originalName,
    required this.exportPath,
    required this.previewPath,
    required this.bytes,
  });
}
