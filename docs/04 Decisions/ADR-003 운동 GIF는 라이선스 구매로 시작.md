---
tags: [adr, content]
status: RepDB 선정 · 라이선스 확보 대기
date: 2026-12-03
---
# ADR-003 운동 GIF는 라이선스 구매로 시작

> [!note] 2026-12-03 변경
> TodaySet 카탈로그를 유지하고, 운동 시범 애니메이션 공급처로 RepDB를 선정했다.

## 상황
운동마다 동작 GIF가 필요. 직접 제작, AI 생성, 라이선스 구매 중 선택.

| 방법 | 시간 (운동 80~100개) | 문제 |
| --- | --- | --- |
| AI 생성 | 약 50~100시간 | 자세 오류가 잦음 (부상 위험), 스타일 통일 어려움, 저작권 보호 안 됨 |
| 직접 촬영 + AI 스타일 변환 | 약 30~40시간 | 촬영 장소·배경 인물 주의 |
| 라이선스 구매 | 연동 1~3일 | 다른 앱과 같은 GIF |

## 결정
라이선스를 확보한 RepDB Standard 애니메이션을 TodaySet 운동 ID에 연결한다. 라이선스와 공식 아카이브를 확보한 뒤 MVP 운동별로 동작·장비·변형이 일치하는 영상이 있는지 확인한다.

## 조건
- 무료 배포판의 JSON·정지 일러스트는 출처 표기 조건이 적용된다. 애니메이션 미리보기는 출시본에 사용하지 않는다.
- 공식 구매 아카이브를 확보한 뒤 모바일 앱 배포 조건에 맞춰 포함한다. 공개 저장소에 원본 영상 아카이브를 올리지 않는다.

## 출처
- [RepDB Standard 상업 라이선스](https://repdb.co/license/)
- [RepDB 무료 배포판 및 제공 형식](https://github.com/RepDB/exercise-dataset)
- [생성형 AI 저작권 안내서 주요 내용 (법률신문)](https://www.lawtimes.co.kr/news/articleView.html?idxno=209882)
- [US Copyright Office AI Report Part 2](https://copyright.gov/newsnet/2025/1060.html)
