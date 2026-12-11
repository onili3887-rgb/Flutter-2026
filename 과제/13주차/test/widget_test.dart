import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:subtrack/main.dart';

class _DelayedLoadStorage extends SubscriptionStorage {
  final Completer<({List<Subscription> subscriptions, int nextId})> completer;

  const _DelayedLoadStorage(this.completer);

  @override
  Future<({List<Subscription> subscriptions, int nextId})> load() {
    return completer.future;
  }
}

class _FailingSaveStorage extends SubscriptionStorage {
  final List<Subscription> initialItems;
  final int initialNextId;

  const _FailingSaveStorage(this.initialItems, this.initialNextId);

  @override
  Future<({List<Subscription> subscriptions, int nextId})> load() async {
    return (subscriptions: initialItems, nextId: initialNextId);
  }

  @override
  Future<void> save(List<Subscription> subscriptions, int nextId) async {
    throw Exception('disk write failed');
  }
}

Future<void> _restartApp(
  WidgetTester tester, {
  SubscriptionStorage storage = const SubscriptionStorage(),
}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpWidget(SubTrackApp(key: UniqueKey(), storage: storage));
  await tester.pumpAndSettle();
}

Future<void> _addSubscription(
  WidgetTester tester, {
  required String name,
  String category = '영상',
  required String amount,
}) async {
  await tester.tap(find.text('구독 추가'));
  await tester.pumpAndSettle();

  await tester.enterText(find.byType(TextFormField).at(0), name);
  await tester.enterText(find.byType(TextFormField).at(1), category);
  await tester.enterText(find.byType(TextFormField).at(2), amount);

  await tester.tap(find.text('다음 결제일 선택'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();

  await tester.tap(find.text('등록하기'));
  await tester.pumpAndSettle();

  // 등록 완료 SnackBar가 하단 '구독 추가' 버튼을 가리지 않도록 표시 시간이 지난 뒤 진행
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AC1 - 초기 빈 화면 확인', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    expect(find.text('SubTrack'), findsOneWidget);
    expect(find.text('0원'), findsOneWidget);
    expect(find.text('구독 0개'), findsOneWidget);
    expect(find.text('등록된 구독이 없습니다.'), findsOneWidget);
    expect(find.text('구독 정보는 이 기기에 저장됩니다.'), findsOneWidget);
  });

  testWidgets('구독 추가 화면 이동 확인', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('구독 추가'));
    await tester.pumpAndSettle();

    expect(find.text('새로운 구독 등록'), findsOneWidget);
    expect(find.text('등록하기'), findsOneWidget);
  });

  testWidgets('AC4 - 빈 서비스명 입력 방지', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('구독 추가'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(2), '5000');

    await tester.tap(find.text('등록하기'));
    await tester.pumpAndSettle();

    expect(find.text('서비스명을 입력하세요.'), findsOneWidget);
  });

  testWidgets('AC5 - 음수 금액 입력 방지', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('구독 추가'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Spotify');

    await tester.enterText(find.byType(TextFormField).at(2), '-1000');

    await tester.tap(find.text('등록하기'));
    await tester.pumpAndSettle();

    expect(find.text('0보다 큰 정수를 입력하세요.'), findsOneWidget);
  });

  testWidgets('FR07 - 구독 삭제 확인 팝업 및 취소 시 기존 데이터 유지', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    await _addSubscription(tester, name: 'Netflix', amount: '13500');
    await _addSubscription(tester, name: 'YouTube', amount: '8900');

    expect(find.text('22,400원'), findsOneWidget);
    expect(find.text('구독 2개'), findsOneWidget);

    await tester.tap(find.byTooltip('구독 삭제').first);
    await tester.pumpAndSettle();

    expect(find.text('구독 삭제'), findsOneWidget);
    expect(find.text('Netflix (13,500원) 구독을 삭제하시겠습니까?'), findsOneWidget);

    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.text('22,400원'), findsOneWidget);
    expect(find.text('구독 2개'), findsOneWidget);
  });

  testWidgets('FR07 - 구독 삭제 확정 시 선택 항목 제거 및 합계·개수 갱신', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    await _addSubscription(tester, name: 'Netflix', amount: '13500');
    await _addSubscription(tester, name: 'YouTube', amount: '8900');

    await tester.tap(find.byTooltip('구독 삭제').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();

    expect(find.text('Netflix'), findsNothing);
    expect(find.text('YouTube'), findsOneWidget);
    // 요약 카드의 월 구독료 합계(8,900원)와 남은 YouTube 카드 금액(8,900원) 총 2곳
    expect(find.text('8,900원'), findsNWidgets(2));
    expect(find.text('구독 1개'), findsOneWidget);
    expect(find.text('구독이 삭제되었습니다.'), findsOneWidget);
  });

  testWidgets('FR07 - 마지막 구독 삭제 시 빈 목록 안내 표시', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    await _addSubscription(tester, name: 'Netflix', amount: '13500');

    await tester.tap(find.byTooltip('구독 삭제').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();

    expect(find.text('Netflix'), findsNothing);
    expect(find.text('0원'), findsOneWidget);
    expect(find.text('구독 0개'), findsOneWidget);
    expect(find.text('등록된 구독이 없습니다.'), findsOneWidget);
    expect(find.text('구독 추가 버튼을 눌러 시작하세요.'), findsOneWidget);
  });

  testWidgets('FR08 - 등록·수정·삭제 후 앱 재실행 시 데이터 및 합계·개수 유지', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    await _addSubscription(tester, name: 'Netflix', amount: '13500');
    await _addSubscription(tester, name: 'YouTube', amount: '8900');

    // 앱 재실행 후 등록 데이터 복원 확인
    await _restartApp(tester);
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('YouTube'), findsOneWidget);
    expect(find.text('22,400원'), findsOneWidget);
    expect(find.text('구독 2개'), findsOneWidget);

    // Netflix 수정 후 앱 재실행 시 변경 사항 유지 확인
    await tester.tap(find.byTooltip('구독 수정').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), '17000');
    await tester.tap(find.text('수정 저장'));
    await tester.pumpAndSettle();

    await _restartApp(tester);
    expect(find.text('17,000원'), findsOneWidget);
    expect(find.text('25,900원'), findsOneWidget);
    expect(find.text('구독 2개'), findsOneWidget);

    // YouTube 삭제 후 앱 재실행 시 재등장하지 않음 확인
    await tester.tap(find.byTooltip('구독 삭제').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();

    await _restartApp(tester);
    expect(find.text('YouTube'), findsNothing);
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('17,000원'), findsNWidgets(2));
    expect(find.text('구독 1개'), findsOneWidget);
  });

  testWidgets('FR08 - 앱 재실행 후에도 고유 ID 중복 방지', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    await _addSubscription(tester, name: 'Netflix', amount: '13500');
    await _addSubscription(tester, name: 'YouTube', amount: '8900');

    // 첫 번째 항목(id=1) 삭제 후 재실행
    await tester.tap(find.byTooltip('구독 삭제').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();

    await _restartApp(tester);

    // 새 구독 추가 시 기존 id(2)와 겹치지 않는 새 id(3) 부여 확인
    await _addSubscription(tester, name: 'Spotify', amount: '10900');

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(SubscriptionStorage.subscriptionsKey)!;
    final list = jsonDecode(raw) as List<dynamic>;
    final ids = list.map((e) => (e as Map<String, dynamic>)['id']).toList();

    expect(ids, [2, 3]);
    expect(ids.toSet().length, 2);
    expect(prefs.getInt(SubscriptionStorage.nextIdKey), 4);
    expect(find.text('19,800원'), findsOneWidget);
    expect(find.text('구독 2개'), findsOneWidget);
  });

  testWidgets('FR08 - 데이터 불러오기 중 등록 동작 방지', (tester) async {
    final completer =
        Completer<({List<Subscription> subscriptions, int nextId})>();

    await tester.pumpWidget(
      SubTrackApp(storage: _DelayedLoadStorage(completer)),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('저장된 구독 정보를 불러오는 중입니다.'), findsOneWidget);

    await tester.tap(find.text('구독 추가'));
    await tester.pump();
    expect(find.text('새로운 구독 등록'), findsNothing);

    completer.complete((subscriptions: <Subscription>[], nextId: 1));
    await tester.pumpAndSettle();

    expect(find.text('등록된 구독이 없습니다.'), findsOneWidget);
    await tester.tap(find.text('구독 추가'));
    await tester.pumpAndSettle();
    expect(find.text('새로운 구독 등록'), findsOneWidget);
  });

  testWidgets('FR08 - 저장 실패 시 오류 안내 및 기존 상태 유지', (tester) async {
    final initialItem = Subscription(
      id: 1,
      serviceName: 'Netflix',
      category: '영상',
      amount: 13500,
      billingCycle: '매월',
      nextPaymentDate: DateTime(2026, 12, 31),
    );

    await tester.pumpWidget(
      SubTrackApp(storage: _FailingSaveStorage([initialItem], 2)),
    );
    await tester.pumpAndSettle();

    // 등록 저장 실패
    await _addSubscription(tester, name: 'YouTube', amount: '8900');
    expect(find.text('YouTube'), findsNothing);
    expect(find.text('구독 1개'), findsOneWidget);

    // 수정 저장 실패
    await tester.tap(find.byTooltip('구독 수정').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(2), '20000');
    await tester.tap(find.text('수정 저장'));
    await tester.pumpAndSettle();
    expect(find.text('구독 정보를 저장하지 못했습니다.'), findsOneWidget);
    expect(find.text('13,500원'), findsNWidgets(2));

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // 삭제 저장 실패
    await tester.tap(find.byTooltip('구독 삭제').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('삭제'));
    await tester.pumpAndSettle();
    expect(find.text('구독 정보를 저장하지 못했습니다.'), findsOneWidget);
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('구독 1개'), findsOneWidget);
  });

  testWidgets('FR08 - 손상된 저장 데이터 시 오류 안내 및 덮어쓰기 방지', (tester) async {
    const corruptedRaw = '{broken_json';
    SharedPreferences.setMockInitialValues({
      SubscriptionStorage.subscriptionsKey: corruptedRaw,
      SubscriptionStorage.nextIdKey: 5,
    });

    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    expect(find.text('저장된 구독 정보를 불러오지 못했습니다.'), findsOneWidget);
    expect(
      find.text('저장된 구독 정보를 불러오지 못했습니다. 기존 데이터 보호를 위해 덮어쓰지 않았습니다.'),
      findsOneWidget,
    );

    // SnackBar가 닫힌 뒤에도 등록 버튼이 비활성화되어 있는지 확인
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final addButton = tester.widget<ElevatedButton>(
      find.ancestor(
        of: find.text('구독 추가'),
        matching: find.byWidgetPredicate((widget) => widget is ElevatedButton),
      ),
    );
    expect(addButton.onPressed, isNull);

    await tester.tap(find.text('구독 추가'));
    await tester.pump();
    expect(find.text('새로운 구독 등록'), findsNothing);

    // 기존 손상된 저장 데이터가 덮어쓰기되지 않았는지 확인
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(SubscriptionStorage.subscriptionsKey), corruptedRaw);
    expect(prefs.getInt(SubscriptionStorage.nextIdKey), 5);
  });

  testWidgets('FR10 · FR11 - 연간 예상 구독료 및 카테고리별 지출 비율 표시', (tester) async {
    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    await _addSubscription(
      tester,
      name: 'Netflix',
      category: '영상',
      amount: '13500',
    );
    await _addSubscription(
      tester,
      name: 'Spotify',
      category: '음악',
      amount: '8900',
    );

    expect(find.text('22,400원'), findsOneWidget);
    expect(find.text('연간 예상 구독료: 268,800원'), findsOneWidget);
    expect(find.text('13,500원 (60.3%)'), findsOneWidget);
    expect(find.text('8,900원 (39.7%)'), findsOneWidget);
  });

  testWidgets('FR12 · FR13 - 다음 결제일 D-Day 표시 및 7일 이내 다가오는 결제 확인', (
    tester,
  ) async {
    final fixedNow = DateTime(2026, 12, 11);
    final items = [
      Subscription(
        id: 1,
        serviceName: 'Netflix',
        category: '영상',
        amount: 13500,
        billingCycle: '매월',
        nextPaymentDate: DateTime(2026, 12, 11),
      ),
      Subscription(
        id: 2,
        serviceName: 'YouTube',
        category: '영상',
        amount: 8900,
        billingCycle: '매월',
        nextPaymentDate: DateTime(2026, 12, 14),
      ),
      Subscription(
        id: 3,
        serviceName: 'Notion',
        category: '생산성',
        amount: 12000,
        billingCycle: '매월',
        nextPaymentDate: DateTime(2026, 12, 25),
      ),
      Subscription(
        id: 4,
        serviceName: 'PastSub',
        category: '기타',
        amount: 5000,
        billingCycle: '매월',
        nextPaymentDate: DateTime(2026, 12, 9),
      ),
    ];

    SharedPreferences.setMockInitialValues({
      SubscriptionStorage.subscriptionsKey: jsonEncode(
        items.map((e) => e.toJson()).toList(),
      ),
      SubscriptionStorage.nextIdKey: 5,
    });

    await tester.pumpWidget(SubTrackApp(nowProvider: () => fixedNow));
    await tester.pumpAndSettle();

    expect(find.text('2건'), findsOneWidget);
    // 다가오는 결제 카드 + 구독 목록 카드 각각 1곳씩
    expect(find.text('D-Day'), findsNWidgets(2));
    expect(find.text('D-3'), findsNWidgets(2));
    expect(find.text('D-14'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('결제일 지남'),
      150,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('결제일 지남'), findsOneWidget);
  });

  testWidgets('FR14 · FR15 - 기존 데이터 호환, 월 예산 저장, 소수점 첫째 자리 사용률 및 초과 경고', (
    tester,
  ) async {
    final existingItems = [
      Subscription(
        id: 1,
        serviceName: 'Netflix',
        category: '영상',
        amount: 13500,
        billingCycle: '매월',
        nextPaymentDate: DateTime(2026, 12, 20),
      ),
      Subscription(
        id: 2,
        serviceName: 'YouTube',
        category: '영상',
        amount: 8900,
        billingCycle: '매월',
        nextPaymentDate: DateTime(2026, 12, 25),
      ),
    ];

    // 예산 키가 없는 기존 저장 데이터만 있는 상태
    SharedPreferences.setMockInitialValues({
      SubscriptionStorage.subscriptionsKey: jsonEncode(
        existingItems.map((e) => e.toJson()).toList(),
      ),
      SubscriptionStorage.nextIdKey: 3,
    });

    await tester.pumpWidget(const SubTrackApp());
    await tester.pumpAndSettle();

    expect(find.text('22,400원'), findsOneWidget);
    expect(find.text('예산 설정'), findsOneWidget);

    // 0 이하 입력 차단 확인
    await tester.tap(find.text('예산 설정'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '0');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.text('0보다 큰 정수를 입력하세요.'), findsOneWidget);

    // 정상 예산 30,000원 저장 -> 사용률 74.7%, 남은 예산 7,600원
    await tester.enterText(find.byType(TextFormField), '30000');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(find.text('사용률 74.7%'), findsOneWidget);
    expect(find.text('남은 예산 7,600원'), findsOneWidget);

    // 재실행 후 예산 유지 확인
    await _restartApp(tester);
    expect(find.text('목표 예산 30,000원 · 현재 지출 22,400원'), findsOneWidget);
    expect(find.text('사용률 74.7%'), findsOneWidget);

    // 예산 초과 테스트 (20,000원으로 변경 -> 사용률 112.0%, 2,400원 초과 경고)
    await tester.tap(find.text('예산 변경'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '20000');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(find.text('사용률 112.0%'), findsOneWidget);
    expect(find.text('예산 2,400원 초과'), findsOneWidget);
  });

  testWidgets('FR17 - 모바일과 웹 화면 크기에서 잘림 없는 반응형 레이아웃 확인', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final items = [
      Subscription(
        id: 1,
        serviceName: 'Netflix',
        category: '영상',
        amount: 13500,
        billingCycle: '매월',
        nextPaymentDate: DateTime(2026, 12, 12),
      ),
      Subscription(
        id: 2,
        serviceName: 'Spotify',
        category: '음악',
        amount: 8900,
        billingCycle: '매월',
        nextPaymentDate: DateTime(2026, 12, 15),
      ),
    ];

    SharedPreferences.setMockInitialValues({
      SubscriptionStorage.subscriptionsKey: jsonEncode(
        items.map((e) => e.toJson()).toList(),
      ),
      SubscriptionStorage.nextIdKey: 3,
      SubscriptionStorage.monthlyBudgetKey: 30000,
    });

    // 모바일 뷰포트 (390x844)
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    await tester.pumpWidget(
      SubTrackApp(nowProvider: () => DateTime(2026, 12, 11)),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('구독 추가'), findsOneWidget);
    expect(find.text('사용률 74.7%'), findsOneWidget);

    // 웹 뷰포트 (1280x800)로 화면 크기 전환
    tester.view.physicalSize = const Size(1280, 800);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('구독 추가'), findsOneWidget);
    expect(find.text('카테고리별 지출 비율'), findsOneWidget);
  });
}
