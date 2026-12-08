# 5주차 작업 컨텍스트

## 1. 작업 목표

할 일 완료·취소 버튼을 통해 상태를 변경하고 남은 할 일 수와 화면을 함께 갱신한다.

## 2. 현재 프로젝트

- 프로젝트명: week05_state_lab
- 개발 도구: VS Code, Flutter, Dart
- 실행 환경: Chrome
- 주요 화면: TaskPage
- 상태 소유자: _TaskPageState

## 3. 관련 파일 및 선택 이유

| 파일 | 선택 이유 |
|---|---|
| lib/main.dart | 실제 상태 및 화면 구현 확인 |
| STATE_CONTEXT_MAP.md | 상태 계약 및 상태 흐름 확인 |
| CONTEXT_PACKET.md | 작업 목표와 제약 확인 |
| PROMPT_COMPARISON.md | AI 응답 비교 결과 기록 |
| evidence/ | 실제 실행 및 검증 증거 |

## 4. 구현 근거

- 5주차 강의자료 및 과제 인수 조건
- StatefulWidget과 setState를 활용한 상태 관리
- 실제 Chrome 실행 화면
- flutter analyze 검사 결과

## 5. 작업 범위 및 제약

- 완료·취소 기능만 구현한다.
- 외부 상태관리 패키지를 추가하지 않는다.
- 서버 및 데이터베이스를 사용하지 않는다.
- 남은 할 일 수를 별도 원본 상태로 저장하지 않는다.
- 관련 없는 플랫폼 설정 파일은 수정하지 않는다.

## 6. 인수 조건

| 조건 | 내용 | 현재 결과 |
|---|---|---|
| AC1 | 초기값과 첫 화면 일치 | 통과 |
| AC2 | 입력에 따른 상태와 화면 변경 | 통과 |
| AC3 | 취소 시 초기 상태로 원복 | 통과 |
| AC4 | 계산값 중복 저장 방지 | 코드 확인 |
| AC5 | 프로젝트와 작업 맥락 일치 | 최종 확인 예정 |
| AC6 | 실제 AI 응답 비교 | 비교 예정 |
| AC7 | 기능·문서·증거 일치 | 제출 전 확인 예정 |

## 7. 실행 및 검증 명령

- flutter run -d chrome
- flutter analyze
- git status

## 8. 실제 검증 결과

- 초기 상태: 남은 할 일 2개
- 완료 상태: 남은 할 일 1개
- 취소 상태: 남은 할 일 2개
- flutter analyze: No issues found! (ran in 5.1s)

## 9. 인계 및 다음 작업

상태 소유자는 _TaskPageState로 결정하였다. 한 화면에서 사용하는 상태이므로 별도의 상태관리 패키지가 필요하지 않다.

다음 수정 시 lib/main.dart와 STATE_CONTEXT_MAP.md를 다시 확인하고 완료·취소 기능을 재검증한다.

남은 작업은 AI 요청 A/B 비교, 증거 파일 정리 및 GitHub 제출이다.