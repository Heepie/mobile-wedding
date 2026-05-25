import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_wedding/builder/adapter/project_exporter.dart';
import 'package:mobile_wedding/builder/model/default_invitation_project.dart';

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
}
