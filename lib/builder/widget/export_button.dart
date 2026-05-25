import 'package:flutter/material.dart';
import 'package:mobile_wedding/builder/adapter/project_exporter.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/builder/model/uploaded_asset.dart';
import 'package:mobile_wedding/builder/platform/export_downloader.dart'
    if (dart.library.html) 'package:mobile_wedding/builder/platform/export_downloader_web.dart';

class ExportButton extends StatelessWidget {
  final InvitationProject project;
  final Iterable<UploadedAsset> uploadedAssets;

  const ExportButton({
    super.key,
    required this.project,
    required this.uploadedAssets,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: () => _downloadExport(context),
      icon: const Icon(Icons.file_download),
      label: const Text('내보내기 ZIP'),
    );
  }

  void _downloadExport(BuildContext context) {
    final bytes = const ProjectExporter().buildZip(
      project: project,
      uploadedAssets: uploadedAssets,
    );
    downloadBytes(bytes, 'wedding-export.zip');
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('내보내기 파일을 생성했습니다.')));
  }
}
