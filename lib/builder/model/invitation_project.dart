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
  final String introImage;
  final String dateVenue;

  const InvitationAnnouncement({
    required this.groomName,
    required this.brideName,
    required this.introImage,
    required this.dateVenue,
  });

  factory InvitationAnnouncement.fromJson(Map<String, Object?> json) {
    return InvitationAnnouncement(
      groomName: json['groomName']! as String,
      brideName: json['brideName']! as String,
      introImage: json['introImage']! as String,
      dateVenue: json['dateVenue']! as String,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'groomName': groomName,
      'brideName': brideName,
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
  final String footerText;

  const InvitationEnding({required this.message, required this.footerText});

  factory InvitationEnding.fromJson(Map<String, Object?> json) {
    return InvitationEnding(
      message: json['message']! as String,
      footerText: json['footerText']! as String,
    );
  }

  Map<String, Object?> toJson() {
    return {'message': message, 'footerText': footerText};
  }
}

/// Builder-side project document. This is an internal format; users edit it
/// through forms and previews rather than JSON.
class InvitationProject {
  final int schemaVersion;
  final InvitationMeta meta;
  final InvitationAnnouncement announcement;
  final InvitationProfile profile;
  final InvitationShare share;
  final InvitationEnding ending;
  final List<InvitationSection> sections;

  const InvitationProject({
    this.schemaVersion = 1,
    required this.meta,
    required this.announcement,
    required this.profile,
    required this.share,
    required this.ending,
    required this.sections,
  });

  factory InvitationProject.fromJson(Map<String, Object?> json) {
    return InvitationProject(
      schemaVersion: json['schemaVersion']! as int,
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
      'meta': meta.toJson(),
      'announcement': announcement.toJson(),
      'profile': profile.toJson(),
      'share': share.toJson(),
      'ending': ending.toJson(),
      'sections': sections.map((section) => section.toJson()).toList(),
    };
  }
}
