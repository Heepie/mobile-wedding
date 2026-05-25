import 'package:flutter/material.dart';

/// Supported media kinds for existing invitation sections.
enum InvitationMediaKind { localImage, remoteImage, video }

/// Builder-side representation of an image or video item.
class InvitationMedia {
  final String id;
  final InvitationMediaKind kind;
  final String path;
  final String? thumbnailPath;
  final bool isWidthBigger;
  final String alignment;

  const InvitationMedia({
    required this.id,
    required this.kind,
    required this.path,
    this.thumbnailPath,
    required this.isWidthBigger,
    this.alignment = 'center',
  });

  factory InvitationMedia.localImage({
    required String id,
    required String path,
    required bool isWidthBigger,
    String alignment = 'center',
  }) {
    return InvitationMedia(
      id: id,
      kind: InvitationMediaKind.localImage,
      path: path,
      isWidthBigger: isWidthBigger,
      alignment: alignment,
    );
  }

  factory InvitationMedia.remoteImage({
    required String id,
    required String path,
    required bool isWidthBigger,
    String alignment = 'center',
  }) {
    return InvitationMedia(
      id: id,
      kind: InvitationMediaKind.remoteImage,
      path: path,
      isWidthBigger: isWidthBigger,
      alignment: alignment,
    );
  }

  factory InvitationMedia.video({
    required String id,
    required String path,
    required String thumbnailPath,
    required bool isWidthBigger,
    String alignment = 'center',
  }) {
    return InvitationMedia(
      id: id,
      kind: InvitationMediaKind.video,
      path: path,
      thumbnailPath: thumbnailPath,
      isWidthBigger: isWidthBigger,
      alignment: alignment,
    );
  }

  factory InvitationMedia.fromJson(Map<String, Object?> json) {
    return InvitationMedia(
      id: json['id']! as String,
      kind: InvitationMediaKind.values.byName(json['kind']! as String),
      path: json['path']! as String,
      thumbnailPath: json['thumbnailPath'] as String?,
      isWidthBigger: json['isWidthBigger']! as bool,
      alignment: json['alignment'] as String? ?? 'center',
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'kind': kind.name,
      'path': path,
      if (thumbnailPath != null) 'thumbnailPath': thumbnailPath,
      'isWidthBigger': isWidthBigger,
      'alignment': alignment,
    };
  }

  Alignment get flutterAlignment {
    return switch (alignment) {
      'topCenter' => Alignment.topCenter,
      'bottomCenter' => Alignment.bottomCenter,
      _ => Alignment.center,
    };
  }
}
