import 'package:mobile_wedding/builder/model/invitation_media.dart';

/// Fixed section families supported by builder v1.
enum InvitationSectionKind {
  greetingGallery,
  dateVenueMap,
  account,
  groomHistory,
  brideHistory,
  attractionHobby,
  finalPhoto,
}

enum InvitationMessageSender { me, you }

enum InvitationMessageKind { text, richText }

enum InvitationConversationUser { me, you }

enum InvitationContentKind {
  text,
  richText,
  mediaList,
  map,
  copyableText,
  copyableTextList,
  video,
  typing,
}

class InvitationContentBlock {
  final InvitationContentKind kind;
  final String text;
  final String title;
  final String description;
  final List<String> copyableTexts;
  final List<InvitationAccountGroup> copyableGroups;
  final List<InvitationMedia> media;
  final Map<String, String> fields;

  const InvitationContentBlock({
    required this.kind,
    this.text = '',
    this.title = '',
    this.description = '',
    this.copyableTexts = const [],
    this.copyableGroups = const [],
    this.media = const [],
    this.fields = const {},
  });

  factory InvitationContentBlock.text(String text) {
    return InvitationContentBlock(kind: InvitationContentKind.text, text: text);
  }

  factory InvitationContentBlock.fromJson(Map<String, Object?> json) {
    return InvitationContentBlock(
      kind: InvitationContentKind.values.byName(json['kind']! as String),
      text: json['text'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      copyableTexts:
          (json['copyableTexts'] as List<Object?>? ?? []).cast<String>(),
      copyableGroups:
          (json['copyableGroups'] as List<Object?>? ?? [])
              .cast<Map<String, Object?>>()
              .map(InvitationAccountGroup.fromJson)
              .toList(),
      media:
          (json['media'] as List<Object?>? ?? [])
              .cast<Map<String, Object?>>()
              .map(InvitationMedia.fromJson)
              .toList(),
      fields: (json['fields'] as Map<String, Object?>? ?? {}).cast(),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'kind': kind.name,
      'text': text,
      'title': title,
      'description': description,
      'copyableTexts': copyableTexts,
      'copyableGroups': copyableGroups.map((group) => group.toJson()).toList(),
      'media': media.map((media) => media.toJson()).toList(),
      'fields': fields,
    };
  }
}

class InvitationConversationItem {
  final String id;
  final InvitationConversationUser from;
  final InvitationConversationUser to;
  final int delayMs;
  final bool typingEnabled;
  final int typingDelayMs;
  final InvitationContentBlock content;

  const InvitationConversationItem({
    required this.id,
    this.from = InvitationConversationUser.me,
    this.to = InvitationConversationUser.you,
    this.delayMs = 1000,
    this.typingEnabled = false,
    this.typingDelayMs = 700,
    required this.content,
  });

  factory InvitationConversationItem.fromJson(Map<String, Object?> json) {
    return InvitationConversationItem(
      id: json['id']! as String,
      from: InvitationConversationUser.values.byName(
        json['from'] as String? ?? InvitationConversationUser.me.name,
      ),
      to: InvitationConversationUser.values.byName(
        json['to'] as String? ?? InvitationConversationUser.you.name,
      ),
      delayMs: json['delayMs'] as int? ?? 1000,
      typingEnabled: json['typingEnabled'] as bool? ?? false,
      typingDelayMs: json['typingDelayMs'] as int? ?? 700,
      content: InvitationContentBlock.fromJson(
        json['content']! as Map<String, Object?>,
      ),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'from': from.name,
      'to': to.name,
      'delayMs': delayMs,
      'typingEnabled': typingEnabled,
      'typingDelayMs': typingDelayMs,
      'content': content.toJson(),
    };
  }
}

class InvitationMessage {
  final String id;
  final InvitationMessageSender sender;
  final InvitationMessageKind kind;
  final String text;
  final int delayMs;
  final bool typingBefore;
  final int? typingDelayMs;

  const InvitationMessage({
    required this.id,
    required this.sender,
    this.kind = InvitationMessageKind.text,
    required this.text,
    required this.delayMs,
    this.typingBefore = false,
    this.typingDelayMs,
  });

  factory InvitationMessage.fromJson(Map<String, Object?> json) {
    return InvitationMessage(
      id: json['id']! as String,
      sender: InvitationMessageSender.values.byName(json['sender']! as String),
      kind: InvitationMessageKind.values.byName(
        json['kind'] as String? ?? InvitationMessageKind.text.name,
      ),
      text: json['text']! as String,
      delayMs: json['delayMs']! as int,
      typingBefore: json['typingBefore'] as bool? ?? false,
      typingDelayMs: json['typingDelayMs'] as int?,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'sender': sender.name,
      'kind': kind.name,
      'text': text,
      'delayMs': delayMs,
      'typingBefore': typingBefore,
      if (typingDelayMs != null) 'typingDelayMs': typingDelayMs,
    };
  }
}

class InvitationAccountGroup {
  final String id;
  final String label;
  final List<String> accounts;

  const InvitationAccountGroup({
    required this.id,
    required this.label,
    required this.accounts,
  });

  factory InvitationAccountGroup.fromJson(Map<String, Object?> json) {
    return InvitationAccountGroup(
      id: json['id']! as String,
      label: json['label']! as String,
      accounts: (json['accounts']! as List<Object?>).cast<String>(),
    );
  }

  Map<String, Object?> toJson() {
    return {'id': id, 'label': label, 'accounts': accounts};
  }
}

class InvitationSection {
  final String id;
  final InvitationSectionKind kind;
  final String label;
  final bool enabled;
  final List<InvitationMessage> messages;
  final List<InvitationMedia> media;
  final List<InvitationConversationItem> conversationItems;
  final Map<String, String> fields;
  final List<InvitationAccountGroup> accountGroups;

  const InvitationSection({
    required this.id,
    required this.kind,
    required this.label,
    this.enabled = true,
    this.messages = const [],
    this.media = const [],
    this.conversationItems = const [],
    this.fields = const {},
    this.accountGroups = const [],
  });

  factory InvitationSection.fromJson(Map<String, Object?> json) {
    return InvitationSection(
      id: json['id']! as String,
      kind: InvitationSectionKind.values.byName(json['kind']! as String),
      label: json['label']! as String,
      enabled: json['enabled'] as bool? ?? true,
      messages:
          (json['messages'] as List<Object?>? ?? [])
              .cast<Map<String, Object?>>()
              .map(InvitationMessage.fromJson)
              .toList(),
      media:
          (json['media'] as List<Object?>? ?? [])
              .cast<Map<String, Object?>>()
              .map(InvitationMedia.fromJson)
              .toList(),
      conversationItems:
          (json['conversationItems'] as List<Object?>? ?? [])
              .cast<Map<String, Object?>>()
              .map(InvitationConversationItem.fromJson)
              .toList(),
      fields: (json['fields'] as Map<String, Object?>? ?? {}).cast(),
      accountGroups:
          (json['accountGroups'] as List<Object?>? ?? [])
              .cast<Map<String, Object?>>()
              .map(InvitationAccountGroup.fromJson)
              .toList(),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'kind': kind.name,
      'label': label,
      'enabled': enabled,
      'messages': messages.map((message) => message.toJson()).toList(),
      'media': media.map((media) => media.toJson()).toList(),
      'conversationItems':
          conversationItems.map((item) => item.toJson()).toList(),
      'fields': fields,
      'accountGroups': accountGroups.map((group) => group.toJson()).toList(),
    };
  }
}
