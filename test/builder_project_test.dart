import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_wedding/builder/model/default_invitation_project.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/builder/model/invitation_section.dart';

void main() {
  test('default builder project preserves editable invitation structure', () {
    final project = buildDefaultInvitationProject();

    expect(project.schemaVersion, 1);
    expect(project.announcement.groomName, '철수');
    expect(project.announcement.brideName, '영희');
    expect(project.sections.map((section) => section.kind), [
      InvitationSectionKind.greetingGallery,
      InvitationSectionKind.dateVenueMap,
      InvitationSectionKind.account,
      InvitationSectionKind.groomHistory,
      InvitationSectionKind.brideHistory,
      InvitationSectionKind.attractionHobby,
      InvitationSectionKind.finalPhoto,
    ]);
    expect(project.sections.every((section) => section.enabled), isTrue);
    expect(project.sections.first.media.length, 11);
    expect(project.sections.last.media.single.path, endsWith('wedding11.jpg'));
    expect(project.share.ogTitle, '철수❤️영희 결혼해요!');
  });

  test('builder project can round-trip through internal json', () {
    final project = buildDefaultInvitationProject();
    final encoded = jsonEncode(project.toJson());
    final decoded = InvitationProject.fromJson(
      jsonDecode(encoded) as Map<String, Object?>,
    );

    expect(decoded.toJson(), project.toJson());
  });
}
