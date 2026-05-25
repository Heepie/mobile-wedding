import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile_wedding/builder/main_builder.dart';

void main() {
  testWidgets('builder switches between invitation and share editing tabs', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await initializeDateFormatting('ko_KR');
    await tester.pumpWidget(const BuilderApp());
    await tester.pump();

    expect(find.text('인사 + 웨딩 사진'), findsWidgets);
    expect(find.text('링크 공유'), findsOneWidget);
    expect(find.text('첫 화면 이미지 업로드'), findsOneWidget);
    expect(find.text('엔딩'), findsOneWidget);

    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();

    expect(find.text('Content 추가'), findsOneWidget);

    await tester.tap(find.text('링크 공유'));
    await tester.pumpAndSettle();

    expect(find.text('공유 제목'), findsOneWidget);
    expect(find.text('공유 이미지 업로드'), findsOneWidget);
    expect(find.text('공유 카드 미리보기'), findsOneWidget);
  });
}
