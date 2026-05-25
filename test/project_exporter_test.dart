import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_wedding/builder/adapter/project_exporter.dart';
import 'package:mobile_wedding/builder/model/default_invitation_project.dart';
import 'package:mobile_wedding/builder/model/invitation_media.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/builder/model/invitation_section.dart';
import 'package:mobile_wedding/builder/model/uploaded_asset.dart';

void main() {
  test('exporter creates developer handoff zip contents', () {
    final project = buildDefaultInvitationProject();
    final bytes = const ProjectExporter().buildZip(
      project: project,
      uploadedAssets: const [],
    );
    final archive = ZipDecoder().decodeBytes(bytes);
    final files = {for (final file in archive.files) file.name: file};

    expect(files.keys, contains('lib/config/wedding_config.dart'));
    expect(
      files.keys,
      contains('lib/repository/local_datasource.generated.dart'),
    );
    expect(files.keys, contains('wedding_builder_project.json'));

    final config = utf8.decode(
      files['lib/config/wedding_config.dart']!.content as List<int>,
    );
    expect(config, contains('class WeddingConfig'));
    expect(config, contains('철수❤️영희 결혼해요!'));

    final datasource = utf8.decode(
      files['lib/repository/local_datasource.generated.dart']!.content
          as List<int>,
    );
    expect(datasource, contains('buildGeneratedConversation'));
    expect(datasource, contains('MediaListContent'));
  });

  test('exporter rewrites upload preview paths to generated asset paths', () {
    final original = buildDefaultInvitationProject();
    final section = original.sections.first;
    final media = section.media.first;
    final previewPath = 'blob:http://localhost/uploaded-image';
    const exportPath = 'assets/images/generated/greeting_gallery_1.png';
    final project = _replaceSection(
      original,
      InvitationSection(
        id: section.id,
        kind: section.kind,
        label: section.label,
        enabled: section.enabled,
        messages: section.messages,
        media: [
          InvitationMedia(
            id: media.id,
            kind: media.kind,
            path: previewPath,
            thumbnailPath: media.thumbnailPath,
            isWidthBigger: media.isWidthBigger,
            alignment: media.alignment,
          ),
          ...section.media.skip(1),
        ],
        fields: section.fields,
        accountGroups: section.accountGroups,
      ),
    );

    final bytes = const ProjectExporter().buildZip(
      project: project,
      uploadedAssets: [
        UploadedAsset(
          mediaId: media.id,
          originalName: 'uploaded.png',
          exportPath: exportPath,
          previewPath: previewPath,
          bytes: Uint8List.fromList([1, 2, 3]),
        ),
      ],
    );
    final archive = ZipDecoder().decodeBytes(bytes);
    final files = {for (final file in archive.files) file.name: file};

    expect(files.keys, contains(exportPath));
    expect(files[exportPath]!.content, [1, 2, 3]);

    final config = utf8.decode(
      files['lib/config/wedding_config.dart']!.content as List<int>,
    );
    final datasource = utf8.decode(
      files['lib/repository/local_datasource.generated.dart']!.content
          as List<int>,
    );
    final projectJson = utf8.decode(
      files['wedding_builder_project.json']!.content as List<int>,
    );

    expect(config, contains(exportPath));
    expect(datasource, contains(exportPath));
    expect(projectJson, contains(exportPath));
    expect(config, isNot(contains(previewPath)));
    expect(datasource, isNot(contains(previewPath)));
    expect(projectJson, isNot(contains(previewPath)));
  });

  test('exporter rewrites upload preview paths inside content blocks', () {
    final original = buildDefaultInvitationProject();
    final section = original.sections.first;
    const previewPath = 'blob:http://localhost/content-image';
    const exportPath = 'assets/images/generated/content_image.png';
    final project = _replaceSection(
      original,
      InvitationSection(
        id: section.id,
        kind: section.kind,
        label: section.label,
        enabled: section.enabled,
        messages: section.messages,
        media: section.media,
        conversationItems: const [
          InvitationConversationItem(
            id: 'custom_media',
            content: InvitationContentBlock(
              kind: InvitationContentKind.mediaList,
              media: [
                InvitationMedia(
                  id: 'custom_media_image',
                  kind: InvitationMediaKind.localImage,
                  path: previewPath,
                  isWidthBigger: true,
                ),
              ],
            ),
          ),
        ],
        fields: section.fields,
        accountGroups: section.accountGroups,
      ),
    );

    final bytes = const ProjectExporter().buildZip(
      project: project,
      uploadedAssets: [
        UploadedAsset(
          mediaId: 'custom_media_image',
          originalName: 'content-image.png',
          exportPath: exportPath,
          previewPath: previewPath,
          bytes: Uint8List.fromList([4, 5, 6]),
        ),
      ],
    );
    final archive = ZipDecoder().decodeBytes(bytes);
    final files = {for (final file in archive.files) file.name: file};
    final datasource = utf8.decode(
      files['lib/repository/local_datasource.generated.dart']!.content
          as List<int>,
    );
    final projectJson = utf8.decode(
      files['wedding_builder_project.json']!.content as List<int>,
    );

    expect(files.keys, contains(exportPath));
    expect(datasource, contains(exportPath));
    expect(projectJson, contains(exportPath));
    expect(datasource, isNot(contains(previewPath)));
    expect(projectJson, isNot(contains(previewPath)));
  });

  test('exporter rewrites announcement and share uploaded images', () {
    final project = buildDefaultInvitationProject();
    const introPreview = 'blob:http://localhost/intro';
    const introExport = 'assets/images/generated/announcement_intro.png';
    const ogPreview = 'blob:http://localhost/og';
    const ogExport = 'assets/images/generated/share_og.png';
    final editedProject = InvitationProject(
      schemaVersion: project.schemaVersion,
      meta: project.meta,
      announcement: InvitationAnnouncement(
        groomName: project.announcement.groomName,
        brideName: project.announcement.brideName,
        introImage: introPreview,
        dateVenue: project.announcement.dateVenue,
      ),
      profile: project.profile,
      share: InvitationShare(
        ogTitle: project.share.ogTitle,
        ogDescription: project.share.ogDescription,
        ogImage: ogPreview,
      ),
      ending: project.ending,
      footer: project.footer,
      contentItems: project.contentItems,
      sections: project.sections,
    );

    final bytes = const ProjectExporter().buildZip(
      project: editedProject,
      uploadedAssets: [
        UploadedAsset(
          mediaId: ProjectExporter.announcementIntroAssetId,
          originalName: 'intro.png',
          exportPath: introExport,
          previewPath: introPreview,
          bytes: Uint8List.fromList([7]),
        ),
        UploadedAsset(
          mediaId: ProjectExporter.shareOgAssetId,
          originalName: 'og.png',
          exportPath: ogExport,
          previewPath: ogPreview,
          bytes: Uint8List.fromList([8]),
        ),
      ],
    );
    final archive = ZipDecoder().decodeBytes(bytes);
    final files = {for (final file in archive.files) file.name: file};
    final config = utf8.decode(
      files['lib/config/wedding_config.dart']!.content as List<int>,
    );
    final projectJson = utf8.decode(
      files['wedding_builder_project.json']!.content as List<int>,
    );

    expect(files.keys, containsAll([introExport, ogExport]));
    expect(config, contains(introExport));
    expect(config, contains(ogExport));
    expect(projectJson, contains(introExport));
    expect(projectJson, contains(ogExport));
    expect(config, isNot(contains(introPreview)));
    expect(config, isNot(contains(ogPreview)));
  });
}

InvitationProject _replaceSection(
  InvitationProject project,
  InvitationSection replacement,
) {
  return InvitationProject(
    schemaVersion: project.schemaVersion,
    contentDriven: false,
    meta: project.meta,
    announcement: project.announcement,
    profile: project.profile,
    share: project.share,
    ending: project.ending,
    footer: project.footer,
    contentItems: project.contentItems,
    sections:
        project.sections
            .map(
              (section) => section.id == replacement.id ? replacement : section,
            )
            .toList(),
  );
}
