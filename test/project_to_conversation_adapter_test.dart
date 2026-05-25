import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_wedding/builder/adapter/project_to_conversation_adapter.dart';
import 'package:mobile_wedding/builder/model/default_invitation_project.dart';
import 'package:mobile_wedding/builder/model/invitation_media.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/builder/model/invitation_section.dart';
import 'package:mobile_wedding/model/content.dart';
import 'package:mobile_wedding/model/conversation.dart';
import 'package:mobile_wedding/model/user.dart';
import 'package:mobile_wedding/repository/local_datasource.dart';

void main() {
  test('default project adapter matches generated datasource conversation', () {
    final project = buildDefaultInvitationProject();
    final adapted = const ProjectToConversationAdapter().build(project);
    final generated = LocalDataSource().getConversationList();

    expect(adapted.map(_summary), generated.map(_summary));
  });

  test('adapter treats local blob image paths as remote preview images', () {
    final original = buildDefaultInvitationProject();
    final section = original.sections.first;
    final media = section.media.first;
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
            path: 'blob:http://localhost/uploaded-image',
            thumbnailPath: media.thumbnailPath,
            isWidthBigger: media.isWidthBigger,
            alignment: media.alignment,
          ),
        ],
        fields: section.fields,
        accountGroups: section.accountGroups,
      ),
    );

    final adapted = const ProjectToConversationAdapter().build(project);
    final mediaList =
        adapted
            .map((item) => item.conversation)
            .whereType<Message>()
            .map((message) => message.content)
            .whereType<MediaListContent>()
            .first;

    expect(mediaList.mediaList.single, isA<RemoteImageContent>());
  });

  test('adapter appends builder conversation content items', () {
    final original = buildDefaultInvitationProject();
    final section = original.sections.first;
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
            id: 'custom_text',
            from: InvitationConversationUser.you,
            to: InvitationConversationUser.me,
            delayMs: 321,
            content: InvitationContentBlock(
              kind: InvitationContentKind.text,
              text: '추가 질문',
            ),
          ),
          InvitationConversationItem(
            id: 'custom_copy',
            delayMs: 654,
            content: InvitationContentBlock(
              kind: InvitationContentKind.copyableText,
              description: '복사 안내',
              copyableTexts: ['국민 123'],
            ),
          ),
        ],
        fields: section.fields,
        accountGroups: section.accountGroups,
      ),
    );

    final adapted = const ProjectToConversationAdapter().build(project);
    final customText = adapted.firstWhere((item) => item.delayMs == 321);
    final customCopy = adapted.firstWhere((item) => item.delayMs == 654);

    expect(_summary(customText), '321:message:you->me:text:추가 질문');
    expect(_summary(customCopy), '654:message:me->you:copyable:복사 안내=국민 123');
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

String _summary(ConversationWithDelay item) {
  return '${item.delayMs}:${_conversation(item.conversation)}';
}

String _conversation(Conversation conversation) {
  return switch (conversation) {
    Start() => 'start',
    End() => 'end',
    Message() =>
      'message:${_user(conversation.from)}->${_user(conversation.to)}:'
          '${_content(conversation.content)}',
  };
}

String _user(User user) {
  return switch (user) {
    User.me => 'me',
    User.you => 'you',
  };
}

String _content(Content content) {
  return switch (content) {
    TextContent() => 'text:${content.text}',
    RichTextContent() => 'rich:${content.text}',
    CopyableTextContent() =>
      'copyable:${content.description}='
          '${content.copyableTextList.join('|')}',
    CopyableTextListContent() =>
      'copyableList:${content.title}:'
          '${content.copyableTextList.map(_content).join(',')}',
    LocalImageContent() => _media('local', content),
    RemoteImageContent() => _media('remote', content),
    VideoContent() => _video(content),
    MediaListContent() =>
      'mediaList:${content.mediaList.map(_mediaContent).join(',')}',
    MapContent() =>
      'map:${_mediaContent(content.image)}:${content.naverLink}:'
          '${content.kakaoLink}',
    TypingContent() => 'typing',
  };
}

String _mediaContent(MediaContent content) {
  return switch (content) {
    LocalImageContent() => _media('local', content),
    RemoteImageContent() => _media('remote', content),
    VideoContent() => _video(content),
  };
}

String _media(String kind, MediaContent content) {
  return '$kind:${content.path}:wide=${content.isWidthBigger}:'
      'align=${_alignment(content.alignment)}';
}

String _video(VideoContent content) {
  return 'video:${content.path}:thumb=${content.thumbnailPath}:'
      'wide=${content.isWidthBigger}:align=${_alignment(content.alignment)}';
}

String _alignment(Alignment alignment) {
  if (alignment == Alignment.center) return 'center';
  if (alignment == Alignment.topCenter) return 'topCenter';
  if (alignment == Alignment.bottomCenter) return 'bottomCenter';
  return alignment.toString();
}
