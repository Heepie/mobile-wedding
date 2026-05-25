import 'package:flutter/material.dart';
import 'package:mobile_wedding/builder/model/invitation_media.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/builder/model/invitation_section.dart';
import 'package:mobile_wedding/model/content.dart';
import 'package:mobile_wedding/model/conversation.dart';
import 'package:mobile_wedding/model/user.dart';

/// Converts builder state into the production conversation model used by the
/// existing invitation widgets.
class ProjectToConversationAdapter {
  const ProjectToConversationAdapter();

  List<ConversationWithDelay> build(InvitationProject project) {
    final conversations = <ConversationWithDelay>[];

    if (project.contentDriven) {
      conversations.addAll(_buildConversationItems(project.contentItems));
    } else {
      for (final section in project.sections) {
        if (!section.enabled) continue;
        conversations.addAll(_buildSection(section));
      }
    }

    conversations.add(End().addDelay(_endDelay(project)));
    return conversations;
  }

  List<ConversationWithDelay> _buildSection(InvitationSection section) {
    final defaultConversations = switch (section.kind) {
      InvitationSectionKind.greetingGallery => _buildGreetingGallery(section),
      InvitationSectionKind.dateVenueMap => _buildDateVenueMap(section),
      InvitationSectionKind.account => _buildAccount(section),
      InvitationSectionKind.groomHistory => _buildGroomHistory(section),
      InvitationSectionKind.brideHistory => _buildBrideHistory(section),
      InvitationSectionKind.attractionHobby => _buildAttractionHobby(section),
      InvitationSectionKind.finalPhoto => _buildFinalPhoto(section),
    };
    return [
      ...defaultConversations,
      ..._buildConversationItems(section.conversationItems),
    ];
  }

  List<ConversationWithDelay> _buildConversationItems(
    Iterable<InvitationConversationItem> items,
  ) {
    final result = <ConversationWithDelay>[];
    for (final item in items) {
      if (item.content.kind == InvitationContentKind.typing) continue;
      if (item.typingEnabled) {
        result.add(
          Message(
            from: _conversationUser(item.from),
            to: _conversationUser(item.to),
            content: TypingContent(),
          ).addDelay(item.typingDelayMs),
        );
      }
      result.add(
        Message(
          from: _conversationUser(item.from),
          to: _conversationUser(item.to),
          content: _contentBlock(item.content),
        ).addDelay(item.delayMs),
      );
    }
    return result;
  }

  List<ConversationWithDelay> _buildGreetingGallery(InvitationSection section) {
    return [
      ..._buildMessages(section.messages),
      if (section.media.isNotEmpty)
        Message(
          from: User.me,
          to: User.you,
          content: MediaListContent(mediaList: _toMediaList(section.media)),
        ).addDelay(1000),
    ];
  }

  List<ConversationWithDelay> _buildDateVenueMap(InvitationSection section) {
    return [
      ..._buildMessages(section.messages),
      if (section.media.isNotEmpty)
        Message(
          from: User.me,
          to: User.you,
          content: MapContent(
            image: _toMedia(section.media.first),
            naverLink: section.fields['naverMapLink'] ?? '',
            kakaoLink: section.fields['kakaoMapLink'] ?? '',
          ),
        ).addDelay(1500),
    ];
  }

  List<ConversationWithDelay> _buildAccount(InvitationSection section) {
    return [
      ..._buildMessages(section.messages),
      Message(
        from: User.me,
        to: User.you,
        content: CopyableTextListContent(
          title: section.fields['copyableTitle'] ?? '',
          copyableTextList:
              section.accountGroups
                  .map(
                    (group) => CopyableTextContent(
                      description: group.label,
                      copyableTextList: group.accounts,
                    ),
                  )
                  .toList(),
        ),
      ).addDelay(1000),
    ];
  }

  List<ConversationWithDelay> _buildGroomHistory(InvitationSection section) {
    final messages = section.messages;
    final beforeMedia = messages.length > 1 ? messages.take(2) : messages;
    final afterMedia =
        messages.length > 2 ? messages.skip(2) : const <InvitationMessage>[];

    return [
      ..._buildMessages(beforeMedia),
      if (section.media.isNotEmpty)
        Message(
          from: User.me,
          to: User.you,
          content: MediaListContent(mediaList: _toMediaList(section.media)),
        ).addDelay(1000),
      ..._buildMessages(afterMedia),
    ];
  }

  List<ConversationWithDelay> _buildBrideHistory(InvitationSection section) {
    return [
      Message(
        from: User.me,
        to: User.you,
        content: TypingContent(),
      ).addDelay(500),
      if (section.media.isNotEmpty)
        Message(
          from: User.me,
          to: User.you,
          content: MediaListContent(mediaList: _toMediaList(section.media)),
        ).addDelay(1000),
      ..._buildMessages(section.messages),
    ];
  }

  List<ConversationWithDelay> _buildAttractionHobby(InvitationSection section) {
    final messages = section.messages;
    final beforeMedia = messages.length > 2 ? messages.take(3) : messages;
    final afterMedia =
        messages.length > 3 ? messages.skip(3) : const <InvitationMessage>[];

    return [
      ..._buildMessages(beforeMedia),
      if (section.media.isNotEmpty)
        Message(
          from: User.me,
          to: User.you,
          content: MediaListContent(mediaList: _toMediaList(section.media)),
        ).addDelay(1000),
      ..._buildMessages(afterMedia),
    ];
  }

  List<ConversationWithDelay> _buildFinalPhoto(InvitationSection section) {
    return [
      for (final message in section.messages)
        if (message.typingBefore && message.typingDelayMs != null)
          Message(
            from: User.me,
            to: User.you,
            content: TypingContent(),
          ).addDelay(message.typingDelayMs!),
      if (section.media.isNotEmpty)
        Message(
          from: User.me,
          to: User.you,
          content: _toMedia(section.media.first),
        ).addDelay(section.messages.firstOrNull?.delayMs ?? 1000),
    ];
  }

  List<ConversationWithDelay> _buildMessages(
    Iterable<InvitationMessage> messages,
  ) {
    final conversations = <ConversationWithDelay>[];
    for (final message in messages) {
      if (message.typingBefore && message.typingDelayMs != null) {
        conversations.add(
          Message(
            from: User.me,
            to: User.you,
            content: TypingContent(),
          ).addDelay(message.typingDelayMs!),
        );
      }

      conversations.add(
        Message(
          from: _fromUser(message.sender),
          to: _toUser(message.sender),
          content: _messageContent(message),
        ).addDelay(message.delayMs),
      );
    }
    return conversations;
  }

  Content _messageContent(InvitationMessage message) {
    return switch (message.kind) {
      InvitationMessageKind.text => TextContent(text: message.text),
      InvitationMessageKind.richText => RichTextContent(text: message.text),
    };
  }

  User _fromUser(InvitationMessageSender sender) {
    return switch (sender) {
      InvitationMessageSender.me => User.me,
      InvitationMessageSender.you => User.you,
    };
  }

  User _toUser(InvitationMessageSender sender) {
    return switch (sender) {
      InvitationMessageSender.me => User.you,
      InvitationMessageSender.you => User.me,
    };
  }

  User _conversationUser(InvitationConversationUser user) {
    return switch (user) {
      InvitationConversationUser.me => User.me,
      InvitationConversationUser.you => User.you,
    };
  }

  Content _contentBlock(InvitationContentBlock content) {
    return switch (content.kind) {
      InvitationContentKind.text => TextContent(text: content.text),
      InvitationContentKind.richText => RichTextContent(text: content.text),
      InvitationContentKind.mediaList => content.media.length == 1
          ? _toMedia(content.media.first)
          : MediaListContent(mediaList: _toMediaList(content.media)),
      InvitationContentKind.map => MapContent(
        image: _toFirstMedia(content.media),
        naverLink: content.fields['naverMapLink'] ?? '',
        kakaoLink: content.fields['kakaoMapLink'] ?? '',
      ),
      InvitationContentKind.copyableText => CopyableTextContent(
        description: content.description,
        copyableTextList: content.copyableTexts,
      ),
      InvitationContentKind.copyableTextList => CopyableTextListContent(
        title: content.title,
        copyableTextList:
            content.copyableGroups.isNotEmpty
                ? content.copyableGroups
                    .map(
                      (group) => CopyableTextContent(
                        description: group.label,
                        copyableTextList: group.accounts,
                      ),
                    )
                    .toList()
                : content.copyableTexts
                    .map(
                      (text) => CopyableTextContent(
                        description: text,
                        copyableTextList: [text],
                      ),
                    )
                    .toList(),
      ),
      InvitationContentKind.video => _toVideoContent(content),
      InvitationContentKind.typing => TypingContent(),
    };
  }

  List<MediaContent> _toMediaList(List<InvitationMedia> media) {
    return media.map(_toMedia).toList();
  }

  MediaContent _toFirstMedia(List<InvitationMedia> media) {
    if (media.isEmpty) {
      return LocalImageContent(path: '', isWidthBigger: true);
    }
    return _toMedia(media.first);
  }

  VideoContent _toVideoContent(InvitationContentBlock content) {
    final media = content.media.firstOrNull;
    return VideoContent(
      path: media?.path ?? content.text,
      thumbnailPath:
          media?.thumbnailPath ?? content.fields['thumbnailPath'] ?? '',
      isWidthBigger: media?.isWidthBigger ?? true,
      alignment: media?.flutterAlignment ?? Alignment.center,
    );
  }

  MediaContent _toMedia(InvitationMedia media) {
    return switch (media.kind) {
      InvitationMediaKind.localImage when _isUrlBackedImage(media.path) =>
        RemoteImageContent(
          path: media.path,
          isWidthBigger: media.isWidthBigger,
          alignment: media.flutterAlignment,
        ),
      InvitationMediaKind.localImage => LocalImageContent(
        path: media.path,
        isWidthBigger: media.isWidthBigger,
        alignment: media.flutterAlignment,
      ),
      InvitationMediaKind.remoteImage => RemoteImageContent(
        path: media.path,
        isWidthBigger: media.isWidthBigger,
        alignment: media.flutterAlignment,
      ),
      InvitationMediaKind.video => VideoContent(
        path: media.path,
        thumbnailPath: media.thumbnailPath ?? '',
        isWidthBigger: media.isWidthBigger,
        alignment: media.flutterAlignment,
      ),
    };
  }

  int _endDelay(InvitationProject project) {
    final finalPhoto = project.sections.where(
      (section) => section.kind == InvitationSectionKind.finalPhoto,
    );
    if (finalPhoto.isEmpty) return 300;
    return int.tryParse(finalPhoto.first.fields['endDelayMs'] ?? '') ?? 300;
  }

  bool _isUrlBackedImage(String path) {
    final lower = path.toLowerCase();
    return lower.startsWith('blob:') ||
        lower.startsWith('data:') ||
        lower.startsWith('http://') ||
        lower.startsWith('https://');
  }
}
