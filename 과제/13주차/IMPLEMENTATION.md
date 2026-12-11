# SubTrack 구현 및 검증 기록 (IMPLEMENTATION.md)

- 기준 정책: `GEMINI.md`
- 적용 스킬: `.agents/skills/prd-check/SKILL.md`
- 기준 문서: `docs/PRD.md`, `docs/week11-development.md`
- 기록 일자: 2026-12-11

## 1. 요구사항별 구현 현황

| 요구사항 ID | 기능명 | 구현 상태 | 확인 근거 | 비고 |
|---|---|---|---|---|
| FR01 | 구독 정보 등록 | 구현 완료 | `lib/main.dart` (`addSubscription`, `AddSubscriptionPage`), `flutter test` 내 등록 화면 이동 및 삭제 테스트의 등록 헬퍼 동작 확인 | 기존 기능 유지 |
| FR02 | 구독 목록 표시 | 구현 완료 | `lib/main.dart` (`ListView.builder` 카드 목록), `flutter test` 통과 | 기존 기능 유지 |
| FR03 | 예상 월 구독료 합계 | 구현 완료 | `lib/main.dart` (`totalAmount`), `flutter test` 내 초기 0원 및 삭제 후 합계 갱신 확인 | 기존 기능 유지 |
| FR04 | 다음 결제일 표시 | 구현 완료 | `lib/main.dart` (`formatDate`, `showDatePicker`) | 기존 기능 유지 |
| FR05 | 입력값 유효성 검사 | 구현 완료 | `flutter test` (`AC4 - 빈 서비스명 입력 방지`, `AC5 - 음수 금액 입력 방지` 통과) | 기존 기능 유지 |
| FR06 | 빈 목록 안내 | 구현 완료 | `flutter test` (`AC1 - 초기 빈 화면 확인`, `FR07 - 마지막 구독 삭제 시 빈 목록 안내 표시` 통과) | 기존 기능 유지 |
| FR07 (수정) | 기존 구독 수정 | 구현 완료 | `lib/main.dart` (`editSubscription`), `docs/week11-development.md`에 11주차 Chrome 수동 확인(AC1~AC6 통과) 기록 | 수정 전용 자동 테스트 **미실행** |
| FR07 (삭제) | 구독 삭제 | 구현 완료 | `lib/main.dart` (`deleteSubscription`, 삭제 아이콘 버튼, `AlertDialog` 확인/취소, 상태 갱신), `test/widget_test.dart` 위젯 테스트 3건 통과 및 Chrome Web 직접 실행 확인 통과 | 자동 검사·직접 확인 모두 통과 |
| FR08 | 로컬 데이터 저장 | 구현 완료 | `pubspec.yaml` (`shared_preferences: ^2.5.6`), `lib/main.dart` (`SubscriptionStorage`, JSON 직렬화, 로딩 중 동작 방지, 저장·불러오기 오류 안내, 손상 데이터 덮어쓰기 방지, `nextId` 중복 방지), `test/widget_test.dart` 영구 저장 전용 테스트 5건 통과 및 Chrome Web(포트 8090) 직접 실행 확인 통과 | 자동 검사·Chrome 직접 확인 모두 통과 (Android **미실행**) |
| FR09 | 결제 알림 | 미구현 | `docs/PRD.md` 후속 검토 항목 (앱 내 D-Day 및 임박 결제 확인으로 대체 보완) | 범위 외 |
| FR10 | 카테고리별 지출 금액 및 비율 그래프 | 구현 완료 | `lib/main.dart` (`categoryStats`, `_buildCategoryChartCard`), `test/widget_test.dart` 위젯 테스트 통과 및 Chrome 확인(음악 57.2%, 영상 42.8%) 통과 | 자동 검사·Chrome 확인 통과 (Android **미실행**) |
| FR11 | 연간 예상 구독료 자동 계산 | 구현 완료 | `lib/main.dart` (`yearlyAmount = totalAmount * 12`, `_buildHeroSummaryCard`), `test/widget_test.dart` 위젯 테스트 통과 및 Chrome 확인(월 20,800원 / 연 249,600원) 통과 | 자동 검사·Chrome 확인 통과 (Android **미실행**) |
| FR12 | 다음 결제일까지 남은 D-Day 표시 | 구현 완료 | `lib/main.dart` (`daysUntilPayment`, `formatDDay`, `_buildDDayBadge`), `test/widget_test.dart` 위젯 테스트 통과 및 Chrome 확인(`Spotify D-3`) 통과 | `D-Day`(당일)·`결제일 지남` 수동 확인 **미실행** (자동 테스트 통과) |
| FR13 | 결제 예정일이 가까운 구독 확인 | 구현 완료 | `lib/main.dart` (`upcomingPayments`, `_buildUpcomingPaymentsCard` 7일 이내 정렬 요약), `test/widget_test.dart` 위젯 테스트 통과 및 Chrome 확인(7일 이내 결제 목록 표시) 통과 | 자동 검사·Chrome 확인 통과 (Android **미실행**) |
| FR14 | 월 예산 설정 및 로컬 저장 | 구현 완료 | `lib/main.dart` (`SubscriptionStorage.monthlyBudgetKey`, `configureBudget`, `_BudgetDialog`), `test/widget_test.dart` 테스트 통과 및 Chrome 확인(0원 차단, 30,000원 F5 새로고침 유지) 통과 | `예산 해제` 수동 확인 **미실행** (Android **미실행**) |
| FR15 | 예산 사용률, 남은 예산, 예산 초과 경고 | 구현 완료 | `lib/main.dart` (`_buildBudgetCard`), `test/widget_test.dart` 테스트 통과 및 Chrome 확인(3,000원 시 693.3%·17,800원 초과 경고 / 30,000원 시 69.3%·남은 예산 9,200원) 통과 | 80% 이상 주의 구간 수동 확인 **미실행** |
| FR16 | 네이비 컬러 기반 현대적 대시보드 디자인 개선 | 구현 완료 | `lib/main.dart` (`navy`/`navyDark` 그라데이션 요약 카드, 섹션 카드 스타일 정리, 기존 기능/안내 문구 유지) 및 Chrome 시각적 확인 통과 | Android **미실행** |
| FR17 | 모바일·웹 화면 크기 대응 반응형 레이아웃 | 구현 완료 | `lib/main.dart` (`LayoutBuilder` 720px 분기), `test/widget_test.dart` 390x844·1280x800 테스트 통과 및 Chrome 확인(PC 2열, 모바일 1열·세로 스크롤·하단 고정 버튼) 통과 | Android **미실행** |

## 2. 검증 결과 구분 기록

### 2-1. 자동 검사 결과 (실행 완료)

| 검사 항목 | 실행 명령어 | 실제 결과 |
|---|---|---|
| 코드 포맷 | `dart format lib test` | 통과 (`Formatted 2 files (0 changed) in 0.04 seconds.`) |
| 정적 분석 | `flutter analyze` | 통과 (`No issues found! (ran in 3.5s)`) |
| 위젯 테스트 | `flutter test` | 통과 (`16개 전체 테스트 통과` — 기존 12건 + FR10~FR17 신규 4건) |

### 2-2. 직접 실행 확인 결과 (수동 확인)

| 확인 항목 | 상태 | 비고 |
|---|---|---|
| FR07 구독 삭제 Chrome Web 직접 실행 확인 | 통과 | 삭제 전(Netflix 13,500원, YouTube 8,900원, 합계 22,400원, 구독 2개) → 팝업 정상 표시 → 취소 시 유지 → Netflix 삭제 후(8,900원, 구독 1개) → YouTube 삭제 후(0원, 구독 0개, 빈 목록 안내 표시) 모두 통과 |
| FR08 로컬 데이터 저장 Chrome Web 직접 실행 확인 (등록·수정·삭제 후 새로고침/재실행 유지) | 통과 | 등록 후 새로고침(22,400원, 구독 2개 유지) → Netflix 수정 후 새로고침(25,900원, 구독 2개 유지) → Netflix 삭제 후 새로고침(YouTube 8,900원, 구독 1개 유지) → 앱 종료 후 동일 8090 포트 재실행(YouTube 8,900원, 구독 1개 유지) 모두 통과 |
| FR10~FR17 고도화 기능 Chrome Web 직접 실행 확인 | 통과 | 기존 YouTube 8,900원 복원 → Spotify 11,900원 등록 → 월 20,800원·연 249,600원 → 음악 57.2%·영상 42.8% 그래프 → Spotify `D-3`·7일 이내 결제 목록 → 예산 0원 차단 → 예산 3,000원(사용률 693.3%, 17,800원 초과 경고) → 예산 30,000원(사용률 69.3%, 남은 예산 9,200원) → F5 새로고침 유지 → PC 2열·모바일 1열·세로 스크롤·하단 고정 버튼 모두 통과 |
| 세부 경계 조건 Chrome 수동 확인 (`D-Day` 당일, `결제일 지남`, `예산 해제`, 예산 80% 이상 주의 구간, 손상 저장 데이터 복구 UI) | **미실행** | 자동 테스트에서는 검증 완료, Chrome 직접 수동 확인은 미실행 |
| Android 환경 실행 확인 | **미실행** | 별도 환경 확인 필요 |
| 기존 구독 수정 기능 단독 자동 테스트 | **미실행** | 전용 단독 위젯 테스트 미작성 (FR08 재실행 테스트 내 수정·복원 흐름은 포함) |

## 3. 남은 작업

- 세부 경계 조건(`D-Day` 당일, `결제일 지남`, `예산 해제`, 예산 80% 이상 주의 구간) Chrome 수동 확인
- Android 환경 실행 확인
- 기존 구독 수정 기능 단독 위젯 테스트 보완
