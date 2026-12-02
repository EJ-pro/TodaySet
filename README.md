# TodaySet

Spin today's workout. 룰렛을 돌리면 오늘 할 운동이 정해지는 헬스 앱 (iOS · Android, 전 세계 출시).

## 처음 실행 (Windows, 저장소 루트에서)
```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1   # pubspec.yaml, android/, ios/ 생성 → analyze → test
flutter run
```
`flutter` 명령을 못 찾으면 Flutter SDK의 `bin` 폴더(예: `C:\src\flutter\bin`)를 PATH에 추가하고 터미널을 다시 여세요.

## 구조
```
lib/
├─ main.dart, app.dart        앱 시작점
├─ core/theme.dart            테마 (라이트·다크)
├─ domain/                    모델, 뽑기 엔진 (순수 Dart, 테스트 있음)
├─ data/sample_exercises.dart 개발용 샘플 운동 36개 (출시 전 라이선스 데이터로 교체)
├─ state/app_state.dart       설정, 다시 돌리기 횟수, 회복 기록 (아직 메모리 저장)
└─ features/                  home(조건 선택) · result(룰렛·고정·다시 돌리기)
test/                         뽑기 규칙 테스트, 화면 흐름 테스트
docs/                         Obsidian 볼트 (기획·개발 문서)
```

## 문서
`docs/` 폴더를 Obsidian에서 "보관소로 폴더 열기"로 여세요. 시작은 `docs/00 Home.md`.

## 상태
- 핵심 흐름(조건 선택 → 룰렛 → 고정·다시 돌리기 → 완료) 동작 코드 작성
- 기기 저장, 운동 진행 화면, GIF, 구독·광고는 아직 없음
