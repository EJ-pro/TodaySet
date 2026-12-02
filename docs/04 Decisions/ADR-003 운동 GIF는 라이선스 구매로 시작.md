---
tags: [adr, content]
status: 결정
date: 2026-12-03
---
# ADR-003 운동 GIF는 라이선스 구매로 시작

## 상황
운동마다 동작 GIF가 필요. 직접 제작, AI 생성, 라이선스 구매 중 선택.

| 방법 | 시간 (운동 80~100개) | 문제 |
| --- | --- | --- |
| AI 생성 | 약 50~100시간 | 자세 오류가 잦음 (부상 위험), 스타일 통일 어려움, 저작권 보호 안 됨 |
| 직접 촬영 + AI 스타일 변환 | 약 30~40시간 | 촬영 장소·배경 인물 주의 |
| 라이선스 구매 | 연동 1~3일 | 다른 앱과 같은 GIF |

## 결정
출시는 **ExerciseDB 데이터셋(1,500개 이상, 일회성 $300, 상업 이용 포함으로 안내)** 으로 한다. 반응이 오면 직접 촬영 + AI 스타일 변환으로 자체 캐릭터 GIF로 교체한다.

## 조건
- 구매 전 약관 원문에서 전 세계 배포·구독 앱 허용 확인
- GitHub의 "무료 ExerciseDB" 복사본은 쓰지 않는다 (출처 불명)

## 출처
- [ExerciseDB 데이터셋](https://exercisedb.gumroad.com/l/exercisedb)
- [ExerciseDB 이용약관](https://exercisedb.notion.site/ExerciseDB-API-Terms-of-Use-226983b728ca8090bf7be79564e4b356)
- [생성형 AI 저작권 안내서 주요 내용 (법률신문)](https://www.lawtimes.co.kr/news/articleView.html?idxno=209882)
- [US Copyright Office AI Report Part 2](https://copyright.gov/newsnet/2025/1060.html)
