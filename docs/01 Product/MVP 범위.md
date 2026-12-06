---
tags: [product, mvp]
updated: 2026-12-03
---
# MVP 범위

"뽑고, 운동하고, 기록이 남는다" 한 바퀴만 완성한다. 로그인 없이 기기에 저장.

| 구분 | 포함 (MVP) | 제외 (다음 단계) |
| --- | --- | --- |
| 뽑기 | 부위 선택 / 전체 랜덤, 3~8개, 고정 후 다시 돌리기 | 나만의 운동 목록 |
| 규칙 | 장비·레벨·회복·순서·허리 부담·중복 | 목표별(근비대·체력) 규칙 |
| 운동 | 약 150개, GIF, 세트·횟수, 세트 체크, 휴식 타이머 | 자체 캐릭터 GIF |
| 기록 | 무게·횟수, 지난 기록 표시, 운동 달력 | 성장 그래프 상세, 1RM |
| 수집 | 운동 도감, 연속 기록 | 카드 등급, 배지 |
| 공유 | 오늘의 공통 뽑기, 결과 카드 | 친구 대결 |
| 계정 | 없음 (기기 저장) | 로그인, 클라우드 백업 |
| 연동 | 없음 | 애플 건강·헬스 커넥트, 애플워치 |

## 화면
전체 화면 10개 + 공통 시트 3개. 목록·흐름은 [[IA]]가 기준이다.

| ID | 화면 | 코드 상태 (2026-12-03) |
| --- | --- | --- |
| S01 | 첫 실행 설정 | ✅ `features/onboarding` |
| S02 | Spin 홈 | ✅ `features/home` |
| S03 | 뽑기 결과 | ✅ `features/result` |
| S04 | 운동 진행 | ✅ `features/workout` (세트 기록, 휴식 타이머, 교체) |
| S05 | 완료 | ✅ `features/done` (공유는 안내만) |
| S06 | History | ✅ `features/history` |
| S07 | 지난 운동 상세 | ✅ `features/history/session_screen.dart` |
| S08 | Collection | ✅ `features/collection` |
| S09 | Me · 설정 | ✅ `features/me` (언어·약관은 안내만) |
| S10 | 플러스 구독 | ✅ `features/plus` + `lib/purchase` (Google Play 결제, Play Console 등록 전) |
| A·B·C | 운동 상세 · 한도 · 교체 시트 | ✅ `features/sheets` (광고는 자리만) |

> 모든 데이터는 아직 메모리에만 있다. 앱을 끄면 기록이 사라진다.