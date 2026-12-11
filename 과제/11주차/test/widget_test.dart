import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:subtrack/main.dart';

void main() {
  testWidgets('AC1 - 초기 빈 화면 확인', (tester) async {
    await tester.pumpWidget(const SubTrackApp());

    expect(find.text('SubTrack'), findsOneWidget);
    expect(find.text('0원'), findsOneWidget);
    expect(find.text('구독 0개'), findsOneWidget);
    expect(find.text('등록된 구독이 없습니다.'), findsOneWidget);
  });

  testWidgets('구독 추가 화면 이동 확인', (tester) async {
    await tester.pumpWidget(const SubTrackApp());

    await tester.tap(find.text('구독 추가'));
    await tester.pumpAndSettle();

    expect(find.text('새로운 구독 등록'), findsOneWidget);
    expect(find.text('등록하기'), findsOneWidget);
  });

  testWidgets('AC4 - 빈 서비스명 입력 방지', (tester) async {
    await tester.pumpWidget(const SubTrackApp());

    await tester.tap(find.text('구독 추가'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(2), '5000');

    await tester.tap(find.text('등록하기'));
    await tester.pumpAndSettle();

    expect(find.text('서비스명을 입력하세요.'), findsOneWidget);
  });

  testWidgets('AC5 - 음수 금액 입력 방지', (tester) async {
    await tester.pumpWidget(const SubTrackApp());

    await tester.tap(find.text('구독 추가'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Spotify');

    await tester.enterText(find.byType(TextFormField).at(2), '-1000');

    await tester.tap(find.text('등록하기'));
    await tester.pumpAndSettle();

    expect(find.text('0보다 큰 정수를 입력하세요.'), findsOneWidget);
  });
}
