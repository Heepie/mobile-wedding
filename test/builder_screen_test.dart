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

    expect(find.text('안내 섹션'), findsOneWidget);
    expect(find.text('링크 공유'), findsOneWidget);
    expect(find.text('대표 이미지 경로'), findsOneWidget);

    await tester.drag(find.byType(ListView).last, const Offset(0, -700));
    await tester.pumpAndSettle();

    expect(find.text('Content 추가'), findsOneWidget);

    await tester.tap(find.text('링크 공유'));
    await tester.pumpAndSettle();

    expect(find.text('공유 제목'), findsOneWidget);
    expect(find.text('공유 이미지 URL/경로'), findsOneWidget);
  });
}
