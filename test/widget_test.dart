import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_wedding/widget/announcement.dart';

void main() {
  testWidgets('renders the default wedding invitation announcement shell', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: Announcement(onShowImmediately: () {}))),
    );

    expect(find.text('철수 영희 결혼해요!'), findsOneWidget);
    expect(find.text('2026년 1월 24일 11시, 보테가마지오'), findsOneWidget);
    expect(find.text('전체 내용 바로 보기'), findsOneWidget);
  });
}
