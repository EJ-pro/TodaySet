---
tags: [decision]
date: 2026-12-06
status: accepted
---
# ADR-008 플러스 결제 - Play 결제 + 서버 확인

## 결정
- 플러스 혜택은 **광고 전부 제거 + 다시 뽑기 무제한** 두 가지만. (나만의 운동 목록·성장 그래프는 만들어진 뒤 다시 결정)
- Google Play 정기 결제 `plus_monthly`, `plus_yearly` (각 기본 요금제 1개). 앱은 `in_app_purchase` 공식 플러그인.
- RevenueCat 대신 **Supabase Edge Function `verify-purchase`** 가 Google Play Developer API로 확인하고 `subscriptions` 테이블에 기록. 플러스는 계정 단위.
- 구매에 `obfuscatedAccountId = sha256(user id)`를 붙여 다른 계정이 같은 영수증을 쓰지 못하게 한다.
- 확인이 끝난 뒤에만 구매를 확인 처리(acknowledge).

## 이유
- 사용자 결정: 예산 없음 → 외부 서비스 비용·의존 없이 이미 쓰는 Supabase로 해결.
- 앱 안의 확인만으로는 조작·환불 후 사용을 막을 수 없다.
- 로그인 필수 앱이라 계정 단위 플러스가 자연스럽고 기기 변경에도 따라간다.

## 영향
- [[기술 구조]]의 "RevenueCat" 줄 교체, [[수익 구조]] 혜택 수정.
- 출시 조건: Play Console 정기 결제 등록, 서비스 계정 + Supabase 비밀키 → [[결제와 플러스]].
- 해지·환불 즉시 반영은 RTDN을 붙이기 전까지 앱 시작·로그인 시점에 반영.
