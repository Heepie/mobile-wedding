import 'package:mobile_wedding/builder/model/invitation_section.dart';

class InvitationMeta {
  final String appTitle;
  final List<String> nameCharacters;
  final String senderDisplayName;
  final String typingGif;

  const InvitationMeta({
    required this.appTitle,
    required this.nameCharacters,
    required this.senderDisplayName,
    required this.typingGif,
  });

  factory InvitationMeta.fromJson(Map<String, Object?> json) {
    return InvitationMeta(
      appTitle: json['appTitle']! as String,
      nameCharacters: (json['nameCharacters']! as List<Object?>).cast<String>(),
      senderDisplayName: json['senderDisplayName']! as String,
      typingGif: json['typingGif']! as String,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'appTitle': appTitle,
      'nameCharacters': nameCharacters,
      'senderDisplayName': senderDisplayName,
      'typingGif': typingGif,
    };
  }
}

class InvitationAnnouncement {
  final String groomName;
  final String brideName;
  final String title;
  final String introImage;
  final String dateVenue;

  const InvitationAnnouncement({
    required this.groomName,
    required this.brideName,
    this.title = '',
    required this.introImage,
    required this.dateVenue,
  });

  String get displayTitle =>
      title.isNotEmpty ? title : '$groomName $brideName 결혼해요!';

  factory InvitationAnnouncement.fromJson(Map<String, Object?> json) {
    return InvitationAnnouncement(
      groomName: json['groomName']! as String,
      brideName: json['brideName']! as String,
      title: json['title'] as String? ?? '',
      introImage: json['introImage']! as String,
      dateVenue: json['dateVenue']! as String,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'groomName': groomName,
      'brideName': brideName,
      'title': title,
      'introImage': introImage,
      'dateVenue': dateVenue,
    };
  }
}

class InvitationProfile {
  final String profileImage;
  final String profileTapImage;

  const InvitationProfile({
    required this.profileImage,
    required this.profileTapImage,
  });

  factory InvitationProfile.fromJson(Map<String, Object?> json) {
    return InvitationProfile(
      profileImage: json['profileImage']! as String,
      profileTapImage: json['profileTapImage']! as String,
    );
  }

  Map<String, Object?> toJson() {
    return {'profileImage': profileImage, 'profileTapImage': profileTapImage};
  }
}

class InvitationShare {
  final String ogTitle;
  final String ogDescription;
  final String ogImage;

  const InvitationShare({
    required this.ogTitle,
    required this.ogDescription,
    required this.ogImage,
  });

  factory InvitationShare.fromJson(Map<String, Object?> json) {
    return InvitationShare(
      ogTitle: json['ogTitle']! as String,
      ogDescription: json['ogDescription']! as String,
      ogImage: json['ogImage']! as String,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'ogTitle': ogTitle,
      'ogDescription': ogDescription,
      'ogImage': ogImage,
    };
  }
}

class InvitationEnding {
  final String message;
  final bool visible;

  const InvitationEnding({required this.message, this.visible = true});

  factory InvitationEnding.fromJson(Map<String, Object?> json) {
    return InvitationEnding(
      message: json['message']! as String,
      visible: json['visible'] as bool? ?? true,
    );
  }

  Map<String, Object?> toJson() {
    return {'message': message, 'visible': visible};
  }
}

class InvitationFooter {
  final String footerText;
  final String appVersion;
  final bool visible;

  const InvitationFooter({
    required this.footerText,
    required this.appVersion,
    this.visible = true,
  });

  factory InvitationFooter.fromJson(Map<String, Object?> json) {
    return InvitationFooter(
      footerText: json['footerText']! as String,
      appVersion: json['appVersion']! as String,
      visible: json['visible'] as bool? ?? true,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'footerText': footerText,
      'appVersion': appVersion,
      'visible': visible,
    };
  }
}

/// Builder-side project document. This is an internal format; users edit it
/// through forms and previews rather than JSON.
class InvitationProject {
  final int schemaVersion;
  final bool contentDriven;
  final InvitationMeta meta;
  final InvitationAnnouncement announcement;
  final InvitationProfile profile;
  final InvitationShare share;
  final InvitationEnding ending;
  final InvitationFooter footer;
  final List<InvitationConversationItem> contentItems;
  final List<InvitationSection> sections;

  const InvitationProject({
    this.schemaVersion = 1,
    this.contentDriven = true,
    required this.meta,
    required this.announcement,
    required this.profile,
    required this.share,
    required this.ending,
    required this.footer,
    this.contentItems = const [],
    required this.sections,
  });

  factory InvitationProject.fromJson(Map<String, Object?> json) {
    return InvitationProject(
      schemaVersion: json['schemaVersion']! as int,
      contentDriven: json['contentDriven'] as bool? ?? false,
      meta: InvitationMeta.fromJson(json['meta']! as Map<String, Object?>),
      announcement: InvitationAnnouncement.fromJson(
        json['announcement']! as Map<String, Object?>,
      ),
      profile: InvitationProfile.fromJson(
        json['profile']! as Map<String, Object?>,
      ),
      share: InvitationShare.fromJson(json['share']! as Map<String, Object?>),
      ending: InvitationEnding.fromJson(
        json['ending']! as Map<String, Object?>,
      ),
      footer: InvitationFooter.fromJson(
        (json['footer'] as Map<String, Object?>?) ??
            {
              'footerText':
                  (json['ending']! as Map<String, Object?>)['footerText'] ?? '',
              'appVersion': 'ver 1.2.0',
            },
      ),
      contentItems:
          (json['contentItems'] as List<Object?>? ?? [])
              .cast<Map<String, Object?>>()
              .map(InvitationConversationItem.fromJson)
              .toList(),
      sections:
          (json['sections']! as List<Object?>)
              .cast<Map<String, Object?>>()
              .map(InvitationSection.fromJson)
              .toList(),
    );
  }

  Map<String, Object?> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'contentDriven': contentDriven,
      'meta': meta.toJson(),
      'announcement': announcement.toJson(),
      'profile': profile.toJson(),
      'share': share.toJson(),
      'ending': ending.toJson(),
      'footer': footer.toJson(),
      'contentItems': contentItems.map((item) => item.toJson()).toList(),
      'sections': sections.map((section) => section.toJson()).toList(),
    };
  }
}
