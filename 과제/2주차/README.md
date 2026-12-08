# 2주차 과제 - 첫 Flutter 실행 증거 묶음

## 1. 개발환경 체크리스트

- [x] git --version 실행
- [x] flutter --version 실행
- [x] flutter doctor -v 실행 및 결과 확인
- [ ] flutter devices 실행 대상 확인

### 개발환경

- OS: Windows 10 Pro 64비트
- Git: 2.56.1.windows.2
- Flutter: 3.50.2
- Dart: 3.14.2
- 개발 도구: VS Code
- Android Studio: Rabbit 3

### 환경 진단 결과

Flutter SDK와 Dart는 정상적으로 설치되었다.
Android SDK가 설치되지 않아 Android toolchain
항목에서 오류가 발생하였다.
Visual Studio 미설치 오류는 Android 앱 개발과
직접적인 관련이 없으므로 설치하지 않았다.

## 2. 첫 Flutter 앱 실행

- 프로젝트 예정 이름: week2_first_app
- 실행 예정 대상: Android Emulator
- 실행 상태: 미완료

Android Studio 설치 후 SDK 구성 요소를
다운로드하는 과정에서 디스크 공간 부족으로
설치가 중단되었다.

오류 메시지:
java.io.IOException: 디스크 공간이 부족합니다.

## 3. GitHub 저장소

https://github.com/onili3887-rgb/Flutter-2026

정상 앱 실행 상태의 Commit ID: 미확보

## 4. 학습기록

### 목표
Flutter 개발환경을 구성하고 Android 가상 기기에서
첫 Flutter 앱을 실행하는 것을 목표로 하였다.

### 관찰
flutter doctor -v 명령을 통해 Flutter와 Dart가
정상적으로 설치된 것을 확인하였다.

### 원인
Android SDK 설치 과정에서 C드라이브의
남은 저장 공간이 0바이트인 것을 확인하였다.

### 행동
Android Studio를 설치하고 디스크 정리 및
Windows 저장소 설정을 통해 남은 용량을 확인하였다.

### 결과
Git과 Flutter 개발환경은 구성하였으나
저장 공간 부족으로 Android SDK 설치와
앱 실행을 완료하지 못하였다.

### 다음
충분한 저장 공간을 확보한 환경에서 Android SDK를
설치하고 flutter doctor -v를 다시 실행할 예정이다.
