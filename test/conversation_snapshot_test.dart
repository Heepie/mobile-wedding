import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_wedding/model/content.dart';
import 'package:mobile_wedding/model/conversation.dart';
import 'package:mobile_wedding/model/user.dart';
import 'package:mobile_wedding/repository/local_datasource.dart';

void main() {
  test('default conversation flow stays stable', () {
    final snapshot = LocalDataSource()
        .getConversationList()
        .map(_conversationSummary)
        .toList(growable: false);

    expect(snapshot, _expectedDefaultConversation);
  });
}

String _conversationSummary(ConversationWithDelay item) {
  final conversation = item.conversation;
  return '${item.delayMs}:${_summarizeConversation(conversation)}';
}

String _summarizeConversation(Conversation conversation) {
  return switch (conversation) {
    Start() => 'start',
    End() => 'end',
    Message() =>
      'message:${_userLabel(conversation.from)}->'
          '${_userLabel(conversation.to)}:${_summarizeContent(conversation.content)}',
  };
}

String _userLabel(User user) {
  return switch (user) {
    User.me => 'me',
    User.you => 'you',
  };
}

String _summarizeContent(Content content) {
  return switch (content) {
    TextContent() => 'text:${content.text}',
    RichTextContent() => 'rich:${content.text}',
    CopyableTextContent() =>
      'copyable:${content.description}='
          '${content.copyableTextList.join('|')}',
    CopyableTextListContent() =>
      'copyableList:${content.title}:'
          '${content.copyableTextList.map(_summarizeContent).join(',')}',
    LocalImageContent() => _summarizeMedia('local', content),
    RemoteImageContent() => _summarizeMedia('remote', content),
    VideoContent() => _summarizeVideo(content),
    MediaListContent() =>
      'mediaList:${content.mediaList.map(_summarizeMediaContent).join(',')}',
    MapContent() =>
      'map:${_summarizeMediaContent(content.image)}:'
          '${content.naverLink}:${content.kakaoLink}',
    TypingContent() => 'typing',
  };
}

String _summarizeMediaContent(MediaContent content) {
  return switch (content) {
    LocalImageContent() => _summarizeMedia('local', content),
    RemoteImageContent() => _summarizeMedia('remote', content),
    VideoContent() => _summarizeVideo(content),
  };
}

String _summarizeMedia(String kind, MediaContent content) {
  return '$kind:${content.path}:wide=${content.isWidthBigger}:'
      'align=${_alignmentLabel(content.alignment)}';
}

String _summarizeVideo(VideoContent content) {
  return 'video:${content.path}:thumb=${content.thumbnailPath}:'
      'wide=${content.isWidthBigger}:align=${_alignmentLabel(content.alignment)}';
}

String _alignmentLabel(Alignment alignment) {
  if (alignment == Alignment.center) return 'center';
  if (alignment == Alignment.topCenter) return 'topCenter';
  if (alignment == Alignment.bottomCenter) return 'bottomCenter';
  return alignment.toString();
}

const _expectedDefaultConversation = [
  '300:message:me->you:typing',
  '1000:message:me->you:text:안녕하세요! 철수, 영희 결혼식에 초대합니다 :)',
  '1000:message:me->you:mediaList:local:assets/images/main/wedding/wedding1.jpeg:wide=false:align=bottomCenter,local:assets/images/main/wedding/wedding2.jpg:wide=true:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/wedding/wedding_3.jpg:wide=false:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/wedding/wedding_4.jpg:wide=false:align=topCenter,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/wedding/wedding_5.jpg:wide=false:align=topCenter,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/wedding/wedding_6.jpg:wide=true:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/wedding/wedding_7.jpg:wide=false:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/wedding/wedding_8.jpg:wide=false:align=topCenter,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/wedding/wedding_9.jpg:wide=true:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/wedding/wedding_10.jpg:wide=true:align=center,local:assets/images/main/wedding/wedding10.jpg:wide=false:align=center',
  '1500:message:you->me:text:와! 축하드려요! 언제, 어디서 하나요?',
  '700:message:me->you:typing',
  '1500:message:me->you:text:2026년 1월 24일(토) 11시,\n서울숲2길 32-14 갤러리아포레 G층\n\'보테가마지오\'에요! 💕\n여기 지도 보내드릴께요!',
  '1500:message:me->you:map:local:assets/images/main/map.jpeg:wide=true:align=center:https://m.place.naver.com/place/31494641/location?subtab=location:https://kko.to/cgz6iQNuaF',
  '1000:message:you->me:text:마음만 전하고 싶으면 어떻게 하나요?',
  '700:message:me->you:typing',
  '1000:message:me->you:text:여기로 보내주시면 돼요!\n감사인사를 전하고 싶어서요, 꼭 연락주세요!',
  '1000:message:me->you:copyableList:버튼을 누르면 복사 돼요.:copyable:신랑=신한 XXY-ZYX-XYZXYZ (김OO)|국민 XYZXYZ-YZ-XXYZYZ (이OO)|국민 ZXYXYZ-XY-YZYXYZ (박OO),copyable:신부=카카오 XYZY-YX-ZYXYZXZ (정OO)|국민 YZXZXY-XZ-XYZXZY (최OO)|카카오 ZXYZ-ZY-XZYXYZX (강OO)',
  '1000:message:you->me:text:철수 영희에 대해 더 궁금해요!',
  '700:message:me->you:typing',
  '1000:message:me->you:text:성장과정을 함께 보시죠! :)',
  '1000:message:me->you:mediaList:local:assets/images/main/history_groom_1.jpg:wide=false:align=topCenter,local:assets/images/main/history_groom_2.jpg:wide=false:align=topCenter,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/history/history_groom_3.jpg:wide=false:align=topCenter,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/history/history_groom_4.jpg:wide=false:align=topCenter,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/history/history_groom_5.jpeg:wide=false:align=topCenter,local:assets/images/main/history_groom_5.jpeg:wide=false:align=topCenter',
  '1000:message:me->you:text:어릴 적부터 레고를 좋아하던 철수는 개발자되었어요. 그리고 사랑, 일, 취미, 관계의 균형을 중요하게 생각하는 친구랍니다!💻',
  '500:message:me->you:typing',
  '1000:message:me->you:mediaList:local:assets/images/main/history_bride_1.jpg:wide=false:align=topCenter,local:assets/images/main/history_bride_2.jpg:wide=true:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/history/history_bride_2.jpeg:wide=true:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/history/history_bride_3.jpg:wide=true:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/history/history_bride_4.jpeg:wide=true:align=center,local:assets/images/main/history_bride_5.jpeg:wide=false:align=topCenter',
  '1000:message:me->you:text:어릴 적부터 흥이 많고 동생들을 잘 돌보던 영희는 초등교사가 되었고, 교육과정과 평가 전문가가 되는 꿈을 가진 친구랍니다!🏫',
  '1000:message:you->me:text:두 분 정말 잘 어울려요!\n어떤 부분이 서로에게 매력이었어요?',
  '700:message:me->you:typing',
  '1500:message:me->you:rich:영희는 **철수의 따뜻한 마음과 책임감**에,\n철수는 **영희의 작은 일에도 감사하고 야무진 모습**에 결혼을 결심했어요.',
  '300:message:me->you:text:우리 둘은 시간을 보내는 방법이 비슷했어요!\n음악과 수영을 즐긴답니다! ㅎㅎ',
  '1000:message:me->you:mediaList:local:assets/images/detail/hobby/hobby_together_1.jpeg:wide=true:align=center,local:assets/images/detail/hobby/hobby_bride_1.jpeg:wide=true:align=center,video:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/hobby/bobby_bride.mp4:thumb=https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/hobby/hobby_bride_video_1.jpeg:wide=true:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/hobby/hobby_groom_1.jpeg:wide=false:align=center,video:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/hobby/bobby_groom.mp4:thumb=https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/hobby/hobby_groom_video_1.jpeg:wide=false:align=topCenter,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/hobby/hobby_groom_2.png:wide=true:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/hobby/hobby_bride_2.png:wide=true:align=center,remote:https://raw.githubusercontent.com/Heepie/mobile-wedding/master/sample/hobby/hobby_together_1.jpeg:wide=true:align=center,local:assets/images/detail/hobby/hobby_swimming_1.jpeg:wide=true:align=center',
  '1000:message:you->me:text:취미가 같아 함께하는 신혼이 더 행복하겠어요!',
  '700:message:me->you:typing',
  '1000:message:me->you:local:assets/images/main/wedding/wedding11.jpg:wide=true:align=center',
  '300:end',
];
