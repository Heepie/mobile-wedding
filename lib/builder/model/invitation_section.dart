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
  final Map<String, String> fields;
  final List<InvitationAccountGroup> accountGroups;

  const InvitationSection({
    required this.id,
    required this.kind,
    required this.label,
    this.enabled = true,
    this.messages = const [],
    this.media = const [],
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
      'fields': fields,
      'accountGroups': accountGroups.map((group) => group.toJson()).toList(),
    };
  }
}
