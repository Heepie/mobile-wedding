import 'package:mobile_wedding/builder/model/invitation_media.dart';
import 'package:mobile_wedding/builder/model/invitation_project.dart';
import 'package:mobile_wedding/builder/model/invitation_section.dart';
import 'package:mobile_wedding/config/wedding_config.dart';
import 'package:mobile_wedding/util/const.dart';

/// Builds the editable builder project that matches the current default app.
InvitationProject buildDefaultInvitationProject() {
  final sections = [
    _greetingGallerySection(),
    _dateVenueMapSection(),
    _accountSection(),
    _groomHistorySection(),
    _brideHistorySection(),
    _attractionHobbySection(),
    _finalPhotoSection(),
  ];
  return InvitationProject(
    meta: InvitationMeta(
      appTitle: WeddingConfig.appTitle,
      nameCharacters: WeddingConfig.nameCharacters,
      senderDisplayName: WeddingConfig.senderDisplayName,
      typingGif: WeddingConfig.typingGif,
    ),
    announcement: InvitationAnnouncement(
      groomName: WeddingConfig.groomName,
      brideName: WeddingConfig.brideName,
      introImage: WeddingConfig.introImage,
      dateVenue: WeddingConfig.announcementDateVenue,
    ),
    profile: InvitationProfile(
      profileImage: WeddingConfig.profileImage,
      profileTapImage: WeddingConfig.profileTapImage,
    ),
    share: InvitationShare(
      ogTitle: WeddingConfig.ogTitle,
      ogDescription: WeddingConfig.ogDescription,
      ogImage: WeddingConfig.ogImage,
    ),
    ending: InvitationEnding(
      message: WeddingConfig.endingMessage,
      visible: WeddingConfig.showEndingSection,
    ),
    footer: InvitationFooter(
      footerText: WeddingConfig.footerText,
      appVersion: appVersion,
      visible: WeddingConfig.showFooterSection,
    ),
    contentItems: _defaultContentItems(sections),
    sections: sections,
  );
}

List<InvitationConversationItem> _defaultContentItems(
  List<InvitationSection> sections,
) {
  return [
    ..._greetingGalleryItems(sections[0]),
    ..._dateVenueMapItems(sections[1]),
    ..._accountItems(sections[2]),
    ..._groomHistoryItems(sections[3]),
    ..._brideHistoryItems(sections[4]),
    ..._attractionHobbyItems(sections[5]),
    ..._finalPhotoItems(sections[6]),
  ];
}

List<InvitationConversationItem> _greetingGalleryItems(
  InvitationSection section,
) {
  return [
    ..._messageItems(section.messages),
    if (section.media.isNotEmpty)
      _item(
        id: '${section.id}_media',
        content: InvitationContentBlock(
          kind: InvitationContentKind.mediaList,
          media: section.media,
        ),
      ),
  ];
}

List<InvitationConversationItem> _dateVenueMapItems(InvitationSection section) {
  return [
    ..._messageItems(section.messages),
    if (section.media.isNotEmpty)
      _item(
        id: '${section.id}_map',
        delayMs: 1500,
        content: InvitationContentBlock(
          kind: InvitationContentKind.map,
          media: [section.media.first],
          fields: section.fields,
        ),
      ),
  ];
}

List<InvitationConversationItem> _accountItems(InvitationSection section) {
  return [
    ..._messageItems(section.messages),
    _item(
      id: '${section.id}_copyable',
      content: InvitationContentBlock(
        kind: InvitationContentKind.copyableTextList,
        title: section.fields['copyableTitle'] ?? '',
        copyableGroups: section.accountGroups,
      ),
    ),
  ];
}

List<InvitationConversationItem> _groomHistoryItems(InvitationSection section) {
  final messages = section.messages;
  final beforeMedia = messages.length > 1 ? messages.take(2) : messages;
  final afterMedia =
      messages.length > 2 ? messages.skip(2) : const <InvitationMessage>[];

  return [
    ..._messageItems(beforeMedia),
    if (section.media.isNotEmpty)
      _item(
        id: '${section.id}_media',
        content: InvitationContentBlock(
          kind: InvitationContentKind.mediaList,
          media: section.media,
        ),
      ),
    ..._messageItems(afterMedia),
  ];
}

List<InvitationConversationItem> _brideHistoryItems(InvitationSection section) {
  return [
    _item(
      id: '${section.id}_typing',
      delayMs: 500,
      content: const InvitationContentBlock(kind: InvitationContentKind.typing),
    ),
    if (section.media.isNotEmpty)
      _item(
        id: '${section.id}_media',
        content: InvitationContentBlock(
          kind: InvitationContentKind.mediaList,
          media: section.media,
        ),
      ),
    ..._messageItems(section.messages),
  ];
}

List<InvitationConversationItem> _attractionHobbyItems(
  InvitationSection section,
) {
  final messages = section.messages;
  final beforeMedia = messages.length > 2 ? messages.take(3) : messages;
  final afterMedia =
      messages.length > 3 ? messages.skip(3) : const <InvitationMessage>[];

  return [
    ..._messageItems(beforeMedia),
    if (section.media.isNotEmpty)
      _item(
        id: '${section.id}_media',
        content: InvitationContentBlock(
          kind: InvitationContentKind.mediaList,
          media: section.media,
        ),
      ),
    ..._messageItems(afterMedia),
  ];
}

List<InvitationConversationItem> _finalPhotoItems(InvitationSection section) {
  final message = section.messages.firstOrNull;
  return [
    if (message?.typingBefore == true && message?.typingDelayMs != null)
      _item(
        id: '${section.id}_typing',
        delayMs: message!.typingDelayMs!,
        content: const InvitationContentBlock(
          kind: InvitationContentKind.typing,
        ),
      ),
    if (section.media.isNotEmpty)
      _item(
        id: '${section.id}_media',
        delayMs: message?.delayMs ?? 1000,
        content: InvitationContentBlock(
          kind: InvitationContentKind.mediaList,
          media: [section.media.first],
        ),
      ),
  ];
}

List<InvitationConversationItem> _messageItems(
  Iterable<InvitationMessage> messages,
) {
  final items = <InvitationConversationItem>[];
  for (final message in messages) {
    if (message.typingBefore && message.typingDelayMs != null) {
      items.add(
        _item(
          id: '${message.id}_typing',
          delayMs: message.typingDelayMs!,
          content: const InvitationContentBlock(
            kind: InvitationContentKind.typing,
          ),
        ),
      );
    }
    items.add(
      _item(
        id: message.id,
        from:
            message.sender == InvitationMessageSender.me
                ? InvitationConversationUser.me
                : InvitationConversationUser.you,
        to:
            message.sender == InvitationMessageSender.me
                ? InvitationConversationUser.you
                : InvitationConversationUser.me,
        delayMs: message.delayMs,
        content: InvitationContentBlock(
          kind:
              message.kind == InvitationMessageKind.richText
                  ? InvitationContentKind.richText
                  : InvitationContentKind.text,
          text: message.text,
        ),
      ),
    );
  }
  return items;
}

InvitationConversationItem _item({
  required String id,
  InvitationConversationUser from = InvitationConversationUser.me,
  InvitationConversationUser to = InvitationConversationUser.you,
  int delayMs = 1000,
  required InvitationContentBlock content,
}) {
  return InvitationConversationItem(
    id: id,
    from: from,
    to: to,
    delayMs: delayMs,
    content: content,
  );
}

InvitationSection _greetingGallerySection() {
  return InvitationSection(
    id: 'greeting_gallery',
    kind: InvitationSectionKind.greetingGallery,
    label: '인사 + 웨딩 사진',
    messages: [
      InvitationMessage(
        id: 'invite_greeting',
        sender: InvitationMessageSender.me,
        text: WeddingConfig.inviteGreeting,
        delayMs: 1000,
        typingBefore: true,
        typingDelayMs: 300,
      ),
    ],
    media: [
      InvitationMedia.localImage(
        id: 'wedding_local_1',
        path: WeddingConfig.localWeddingImages[0],
        isWidthBigger: false,
        alignment: 'bottomCenter',
      ),
      InvitationMedia.localImage(
        id: 'wedding_local_2',
        path: WeddingConfig.localWeddingImages[1],
        isWidthBigger: true,
      ),
      for (
        var index = 0;
        index < WeddingConfig.remoteWeddingImages.length;
        index++
      )
        InvitationMedia.remoteImage(
          id: 'wedding_remote_${index + 1}',
          path: WeddingConfig.remoteWeddingImages[index],
          isWidthBigger: _weddingRemoteWidth[index],
          alignment: _weddingRemoteAlignment[index],
        ),
      InvitationMedia.localImage(
        id: 'wedding_local_3',
        path: WeddingConfig.localWeddingImages[2],
        isWidthBigger: false,
      ),
    ],
  );
}

InvitationSection _dateVenueMapSection() {
  return InvitationSection(
    id: 'date_venue_map',
    kind: InvitationSectionKind.dateVenueMap,
    label: '날짜/장소 안내',
    messages: [
      InvitationMessage(
        id: 'question_when',
        sender: InvitationMessageSender.you,
        text: WeddingConfig.questionWhen,
        delayMs: 1500,
      ),
      InvitationMessage(
        id: 'date_venue_message',
        sender: InvitationMessageSender.me,
        text: WeddingConfig.dateVenueMessage,
        delayMs: 1500,
        typingBefore: true,
        typingDelayMs: 700,
      ),
    ],
    media: [
      InvitationMedia.localImage(
        id: 'map',
        path: WeddingConfig.mapImage,
        isWidthBigger: true,
      ),
    ],
    fields: {
      'naverMapLink': WeddingConfig.naverMapLink,
      'kakaoMapLink': WeddingConfig.kakaoMapLink,
    },
  );
}

InvitationSection _accountSection() {
  return InvitationSection(
    id: 'account',
    kind: InvitationSectionKind.account,
    label: '축의금 안내',
    messages: [
      InvitationMessage(
        id: 'question_account',
        sender: InvitationMessageSender.you,
        text: WeddingConfig.questionAccount,
        delayMs: 1000,
      ),
      InvitationMessage(
        id: 'account_guide',
        sender: InvitationMessageSender.me,
        text: WeddingConfig.accountGuideMessage,
        delayMs: 1000,
        typingBefore: true,
        typingDelayMs: 700,
      ),
    ],
    fields: {'copyableTitle': WeddingConfig.copyableTitle},
    accountGroups: [
      InvitationAccountGroup(
        id: 'groom_accounts',
        label: WeddingConfig.groomSideLabel,
        accounts: WeddingConfig.groomAccounts,
      ),
      InvitationAccountGroup(
        id: 'bride_accounts',
        label: WeddingConfig.brideSideLabel,
        accounts: WeddingConfig.brideAccounts,
      ),
    ],
  );
}

InvitationSection _groomHistorySection() {
  return InvitationSection(
    id: 'groom_history',
    kind: InvitationSectionKind.groomHistory,
    label: '신랑 성장과정',
    messages: [
      InvitationMessage(
        id: 'question_history',
        sender: InvitationMessageSender.you,
        text: WeddingConfig.questionHistory,
        delayMs: 1000,
      ),
      InvitationMessage(
        id: 'history_intro',
        sender: InvitationMessageSender.me,
        text: WeddingConfig.historyIntro,
        delayMs: 1000,
        typingBefore: true,
        typingDelayMs: 700,
      ),
      InvitationMessage(
        id: 'groom_history_description',
        sender: InvitationMessageSender.me,
        text: WeddingConfig.groomHistoryDescription,
        delayMs: 1000,
      ),
    ],
    media: [
      InvitationMedia.localImage(
        id: 'groom_history_local_1',
        path: WeddingConfig.localGroomHistoryImages[0],
        isWidthBigger: false,
        alignment: 'topCenter',
      ),
      InvitationMedia.localImage(
        id: 'groom_history_local_2',
        path: WeddingConfig.localGroomHistoryImages[1],
        isWidthBigger: false,
        alignment: 'topCenter',
      ),
      for (
        var index = 0;
        index < WeddingConfig.remoteGroomHistoryImages.length;
        index++
      )
        InvitationMedia.remoteImage(
          id: 'groom_history_remote_${index + 1}',
          path: WeddingConfig.remoteGroomHistoryImages[index],
          isWidthBigger: false,
          alignment: 'topCenter',
        ),
      InvitationMedia.localImage(
        id: 'groom_history_local_3',
        path: WeddingConfig.localGroomHistoryImages[2],
        isWidthBigger: false,
        alignment: 'topCenter',
      ),
    ],
  );
}

InvitationSection _brideHistorySection() {
  return InvitationSection(
    id: 'bride_history',
    kind: InvitationSectionKind.brideHistory,
    label: '신부 성장과정',
    messages: [
      InvitationMessage(
        id: 'bride_history_description',
        sender: InvitationMessageSender.me,
        text: WeddingConfig.brideHistoryDescription,
        delayMs: 1000,
      ),
    ],
    media: [
      InvitationMedia.localImage(
        id: 'bride_history_local_1',
        path: WeddingConfig.localBrideHistoryImages[0],
        isWidthBigger: false,
        alignment: 'topCenter',
      ),
      InvitationMedia.localImage(
        id: 'bride_history_local_2',
        path: WeddingConfig.localBrideHistoryImages[1],
        isWidthBigger: true,
      ),
      for (
        var index = 0;
        index < WeddingConfig.remoteBrideHistoryImages.length;
        index++
      )
        InvitationMedia.remoteImage(
          id: 'bride_history_remote_${index + 1}',
          path: WeddingConfig.remoteBrideHistoryImages[index],
          isWidthBigger: true,
        ),
      InvitationMedia.localImage(
        id: 'bride_history_local_3',
        path: WeddingConfig.localBrideHistoryImages[2],
        isWidthBigger: false,
        alignment: 'topCenter',
      ),
    ],
  );
}

InvitationSection _attractionHobbySection() {
  return InvitationSection(
    id: 'attraction_hobby',
    kind: InvitationSectionKind.attractionHobby,
    label: '서로의 매력 + 취미',
    messages: [
      InvitationMessage(
        id: 'question_attraction',
        sender: InvitationMessageSender.you,
        text: WeddingConfig.questionAttraction,
        delayMs: 1000,
      ),
      InvitationMessage(
        id: 'attraction_answer',
        sender: InvitationMessageSender.me,
        kind: InvitationMessageKind.richText,
        text: WeddingConfig.attractionAnswer,
        delayMs: 1500,
        typingBefore: true,
        typingDelayMs: 700,
      ),
      InvitationMessage(
        id: 'hobby_message',
        sender: InvitationMessageSender.me,
        text: WeddingConfig.hobbyMessage,
        delayMs: 300,
      ),
      InvitationMessage(
        id: 'hobby_reaction',
        sender: InvitationMessageSender.you,
        text: WeddingConfig.hobbyReaction,
        delayMs: 1000,
      ),
    ],
    media: [
      InvitationMedia.localImage(
        id: 'hobby_local_1',
        path: WeddingConfig.localHobbyImages[0],
        isWidthBigger: true,
      ),
      InvitationMedia.localImage(
        id: 'hobby_local_2',
        path: WeddingConfig.localHobbyImages[1],
        isWidthBigger: true,
      ),
      InvitationMedia.video(
        id: 'hobby_bride_video',
        path: WeddingConfig.hobbyBrideVideo,
        thumbnailPath: WeddingConfig.hobbyBrideVideoThumbnail,
        isWidthBigger: true,
      ),
      InvitationMedia.remoteImage(
        id: 'hobby_remote_1',
        path: WeddingConfig.remoteHobbyImages[0],
        isWidthBigger: false,
      ),
      InvitationMedia.video(
        id: 'hobby_groom_video',
        path: WeddingConfig.hobbyGroomVideo,
        thumbnailPath: WeddingConfig.hobbyGroomVideoThumbnail,
        isWidthBigger: false,
        alignment: 'topCenter',
      ),
      for (
        var index = 1;
        index < WeddingConfig.remoteHobbyImages.length;
        index++
      )
        InvitationMedia.remoteImage(
          id: 'hobby_remote_${index + 1}',
          path: WeddingConfig.remoteHobbyImages[index],
          isWidthBigger: true,
        ),
      InvitationMedia.localImage(
        id: 'hobby_local_3',
        path: WeddingConfig.localHobbyImages[2],
        isWidthBigger: true,
      ),
    ],
  );
}

InvitationSection _finalPhotoSection() {
  return InvitationSection(
    id: 'final_photo',
    kind: InvitationSectionKind.finalPhoto,
    label: '마지막 사진',
    messages: [
      const InvitationMessage(
        id: 'final_photo_trigger',
        sender: InvitationMessageSender.me,
        text: '',
        delayMs: 1000,
        typingBefore: true,
        typingDelayMs: 700,
      ),
    ],
    media: [
      InvitationMedia.localImage(
        id: 'final_wedding_photo',
        path: WeddingConfig.localWeddingImages[3],
        isWidthBigger: true,
      ),
    ],
    fields: const {'endDelayMs': '300'},
  );
}

const _weddingRemoteWidth = [
  false,
  false,
  false,
  true,
  false,
  false,
  true,
  true,
];
const _weddingRemoteAlignment = [
  'center',
  'topCenter',
  'topCenter',
  'center',
  'center',
  'topCenter',
  'center',
  'center',
];
