---
tags: [dev]
updated: 2026-12-06
---
# Supabase 연동과 로그인

결정 배경 → [[ADR-006 로그인 필수, 국가별 로그인 수단]] · 서버 선택 → [[ADR-004 로컬 DB는 drift, 서버는 Supabase]]

## 지금 상태 (2026-12-04)
| 영역 | 상태 | 위치 |
| --- | --- | --- |
| 서버 스키마·RLS·계정 삭제 함수 | ✅ 서울 프로젝트에 적용 | `supabase/migrations/20261204000000_init.sql` |
| 설정값 주입 | ✅ `--dart-define-from-file=.env.json` | `lib/core/env.dart`, `.env.example.json` |
| 국가별 로그인 수단 | ✅ 순수 함수 + 테스트 | `lib/auth/login_provider.dart`, `test/login_provider_test.dart` |
| 로그인 서비스 | ✅ Google·카카오 **실기기(갤럭시 S22 Ultra) 로그인 성공** 2026-12-04, Apple은 웹 OAuth(미검증) | `lib/auth/supabase_auth_service.dart` |
| 로그인 화면·흐름 | ✅ 건강 안내 → 로그인 → 온보딩 | `lib/features/auth/login_screen.dart`, `lib/app.dart` |
| 내 정보 › 계정 (로그아웃·계정 삭제 + 확인창) | ✅ | `lib/features/me/me_screen.dart` |
| 동기화 | ✅ 구현 (2026-12-06), 실기기 미검증 | `lib/sync/` (engine, controller, supabase_sync_remote), `DriftRepository` |
| 로그아웃·계정 삭제 시 기기 DB 비우기 | ✅ 마지막 업로드 시도 → 못 올린 개수 경고 → 비우기 | `SyncController.prepareSignOut / clearLocal` |
| 건강정보 별도 동의 | ✅ 내 정보 › 계정 › 체중·부상 백업 (기본 꺼짐, 끄면 서버에서 삭제) | `features/profile/health_sync_sheet.dart` |

`.env.json`이 없으면 Supabase를 켜지 않고 **로그인 없이 로컬로만** 돈다 (개발·테스트용). 출시 빌드는 반드시 키를 넣어 빌드한다.

## 로그인 수단: 국가별로 다르게
기준은 **폰의 지역 설정**(`PlatformDispatcher.locale.countryCode`). 앱 언어는 사용자가 바꿀 수 있어서 기준으로 쓰지 않는다. 지역 정보가 없으면 언어로 판단한다.

| 지역 | 먼저 보이는 버튼 | "다른 방법으로 로그인" |
| --- | --- | --- |
| 한국 (KR) | 카카오, Google | — |
| 그 외 | Google | 카카오 |
| iOS (모든 지역) | 위 목록 + **Apple** | |

- 해외는 Google 하나면 안드로이드 사용자 거의 전부가 된다. iOS는 다른 소셜 로그인을 넣으면 Apple 로그인도 사실상 필수다 (App Store 심사 지침 4.8).
- 해외에 있는 한국인, 한국에 온 외국인은 "다른 방법으로 로그인"으로 해결한다.
- 국가 추가는 `kakaoFirstCountries`나 `primaryProviders`만 고치면 된다. (일본·대만·태국의 LINE은 Supabase 기본 제공이 아니라 별도 OIDC 설정이 필요. 수요 생기면 검토)
- 출시 전: 버튼을 각 사의 공식 디자인 자산으로 교체 (카카오 로그인 버튼 가이드, Google 로그인 브랜딩, Apple HIG).

### 방식: 전부 네이티브 → ID 토큰 → Supabase
| 수단 | 앱 쪽 | Supabase 호출 |
| --- | --- | --- |
| Google | `google_sign_in` 7 (안드로이드 Credential Manager) | `signInWithIdToken(google)` |
| 카카오 | `kakao_flutter_sdk_user` 2 (카카오톡 앱 → 없으면 카카오계정 웹) | `signInWithIdToken(kakao)` |
| Apple | 웹 OAuth (전 플랫폼). iOS 출시 때 `sign_in_with_apple`이 Flutter 내장 Kotlin을 지원하면 네이티브로 교체 | `signInWithOAuth(apple)` |

브라우저를 거치지 않아서 빠르고 이탈이 적다. 세션은 supabase_flutter가 폰에 저장하고 자동 갱신하므로 **한 번 로그인하면 오프라인에서도 앱을 쓸 수 있다.**

⚠️ 카카오 함정: 카카오 ID 토큰의 `aud`(대상)는 토큰을 받은 **앱 키**다. 앱은 네이티브 앱 키로 로그인하므로 Supabase › Kakao의 Client ID에 **네이티브 앱 키**를 넣어야 한다 (REST API 키를 넣으면 "unacceptable aud" 오류). 실기기에서 첫 로그인 때 반드시 확인.

## 앱 흐름
```
인트로 → 건강 안내(최초 1회) → 로그인(필수) → 온보딩(최초 1회) → 홈
```
- 로그아웃하면 로그인 화면으로 돌아간다 (`AuthScope` 변경 감지).
- 계정 삭제: 내 정보 › 계정 삭제 → 확인창 → 서버 함수 `delete_my_account()` → 모든 서버 행 연쇄 삭제 → 카카오 연결 끊기 → 로그아웃.
- Google Play는 **앱 밖에서 계정 삭제를 요청할 웹 주소**도 요구한다 (스토어 등록정보 › 데이터 보안). 출시 전 간단한 안내 페이지 필요.

## 개인정보 (놓치면 안 되는 것)
1. **부상 부위·체중은 건강 정보 = 민감정보** (개인정보 보호법 23조). 서버로 보내려면 다른 항목과 **분리된 별도 동의**가 필요하다.
   → 결정: 기본은 **기기에만 저장**. "몸 상태 정보도 백업" 별도 동의를 받은 경우에만 `body_weights`·부상 설정을 동기화. 동의 기록은 `consents` 테이블에 남긴다 (철회도 새 행으로).
2. **서버 지역은 서울(Northeast Asia, Seoul)** 로 만든다. 지연이 적다. Supabase는 해외 법인이므로 처리방침에 수탁·국외 이전 항목(업체명, 국가, 항목, 목적, 보유기간)은 어쨌든 적는다.
3. 수집 항목 최소화: 카카오 동의항목은 닉네임·프로필사진 정도만. 이메일(`account_email`)은 비즈 앱 전환이 필요하고 꼭 필요하지 않다 → Supabase에서 "Allow users without an email" 켜기.
4. 처리방침·약관 링크는 로그인 화면 문구와 내 정보에 연결 (현재 "출시 전 추가 예정").
5. 운동 기록 자체(세트·횟수·무게)는 건강 정보로 보기 어렵지만, 처리방침에 항목으로 명시한다.

## 서버 스키마
폰 DB(`lib/data/db/database.dart`)와 같은 이름·컬럼 + `user_id`.

| 테이블 | 키 | 비고 |
| --- | --- | --- |
| `workout_sessions` | `id` | `unique(id, user_id)` |
| `exercise_logs` | `id` | FK `(session_id, user_id)` → sessions. 남의 세션을 가리킬 수 없음 |
| `set_logs` | `id` | FK `(exercise_log_id, user_id)` → exercise_logs |
| `hidden_exercises` | `(user_id, exercise_id)` | |
| `app_settings` | `(user_id, setting_key)` | 계정을 따라가는 키만 |
| `body_weights` | `id` | 건강 정보: 별도 동의 시에만 |
| `consents` | `id` (자동) | 약관·처리방침·건강정보 동의 기록, 추가만 가능 |

공통 규칙
- `updated_at`: 폰 시계. 충돌 시 늦은 쪽이 이김.
- `server_updated_at`: 서버 시계, 트리거가 넣음. **가져오기 기준점**은 이것만 쓴다 (폰 시계는 틀릴 수 있음).
- 삭제는 `deleted_at` 표시. 클라이언트에는 DELETE 권한 자체가 없다. 진짜 삭제는 계정 삭제 때만.
- RLS: 로그인한 사용자는 `user_id = auth.uid()`인 행만 읽기·쓰기. 비로그인(anon)은 권한 없음.
- 값 범위 검사(CHECK): 무게 0~2000kg, 체중 20~700kg, 횟수·초 상한 등.

## 동기화 설계 (구현됨)
| 항목 | 방식 |
| --- | --- |
| 원칙 | 로컬 우선. 화면은 지금처럼 SQLite에만 쓴다. 오프라인이 기본 |
| 언제 | 로그인 직후, 앱이 앞으로 돌아올 때, 기록 저장 3초 뒤(묶어서). 내 정보 › 백업을 누르면 바로 |
| 변경 추적 | 로컬 스키마 4의 `sync_outbox`(seq, kind, row_key). 로컬 쓰기와 같은 트랜잭션에서 기록. 서버에서 받은 쓰기는 기록 안 함 |
| 올리기 | outbox의 행을 부모→자식 순서로 upsert(세션은 운동·세트 통째로). 성공하면 그때까지의 seq만 지움(올리는 중에 생긴 변경은 남음) |
| 받기 | 테이블마다 커서 `(server_updated_at, 키)` 이후 행을 500개씩. 같은 서버 시각의 행도 빠짐없이 |
| 충돌 | updated_at이 늦은 쪽이 이김. 폰: 더 새로울 때만 덮어씀(같으면 내 것이 돌아온 것이라 건너뜀). 서버: `keep_newer` 트리거가 오래된 upsert를 무시 |
| 부모 없는 자식 | 받는 도중 다른 폰이 올린 세션의 운동이 먼저 오면 그 테이블 커서를 멈추고 한 번 더 받음(유실 없음) |
| 서버 제한 | CHECK에 걸릴 값(예: 체중 20kg 미만, 횟수 1만 초과)은 올리지 않고 폰에만 둠 → 한 행 때문에 동기화 전체가 막히지 않음 |
| 첫 로그인 | 이 폰에 주인(`sync.owner`)이 없으면 기존 기록을 전부 올림, 계정 기록을 받는 동안 로딩 화면(최대 15초) |
| 로그아웃 | 마지막 업로드 시도 → 못 올린 개수, 백업 안 하는 체중·부상이 있으면 경고 → 로그아웃 → 기기 데이터 비우기(언어·건강 안내 확인은 유지) |
| 계정 삭제 | 서버 삭제 → 기기 데이터 비우기 |
| 건강정보 | `healthSync` 설정(계정 단위)이 켜졌을 때만 체중·부상 업로드. 켜면 동의 기록 + 기존 체중·부상을 올림. 끄면 철회 기록 + 서버에서 삭제(`delete_my_health_data`) |

알려진 한계: 폰 A에서 건강정보 백업을 끈 직후, 아직 꺼진 걸 모르는 폰 B가 올리던 체중이 다시 올라갈 수 있다(B가 다음 동기화에서 꺼짐을 받으면 멈춤). 드문 경우라 1.0에선 두고 처리방침에 맞게 재검토.

### 설정 키 분류
| 계정을 따라감 (동기화) | 기기에만 |
| --- | --- |
| 장비, 레벨, 단위, 뽑기 부위·개수, 키, 출생 연도, 성별 | 언어, 건강 안내 확인, 온보딩 완료, 다시 뽑기 남은 횟수*, 동기화 커서 |
| 부상 부위·메모 → **건강정보 동의 시에만** | |

\* 다시 뽑기 횟수는 재설치로 초기화되는 악용 여지가 있지만 1.0에선 기기 단위로 둔다.

## 세팅 순서 (키 발급)

### Supabase 프로젝트 (2026-12-04 생성)
| 항목 | 값 |
| --- | --- |
| 프로젝트 | `TodaySet` (ref `gaudogzaljvrkhqaburl`), 리전 ap-northeast-2 (서울), EJ-pro's Org, Free |
| URL | `https://gaudogzaljvrkhqaburl.supabase.co` |
| 콜백 URL (Google·카카오 콘솔에 등록) | `https://gaudogzaljvrkhqaburl.supabase.co/auth/v1/callback` |
| 적용된 마이그레이션 | `init`, `fk_covering_indexes` (테이블 7개, RLS 정책 20개) |
| 공개 키 | `.env.json`에 기록 (git 제외) |

보안 검사 경고 1건: `delete_my_account()`를 로그인 사용자가 실행 가능 → **의도된 것**(본인 계정만 삭제, `auth.uid()` 기준).

### 등록할 값 (비밀 아님)
| 항목 | 값 |
| --- | --- |
| 패키지명 / 번들 ID | `com.ejpro.todayset` |
| 로그인 콜백 딥링크 | `com.ejpro.todayset://login-callback` |
| 디버그 키 SHA-1 (이 PC `~/.android/debug.keystore`) | `EA:EF:8D:81:C4:75:15:E3:A3:99:0E:46:8E:8F:3B:D4:3B:C7:7C:01` |
| 디버그 키 해시 (카카오용, SHA-1 Base64) | `6u+NgcR1FeOjmQ5Gjo871DvHfAE=` |
| 업로드 키 SHA-1 / 키 해시 | 아직 없음 (출시용 키스토어 만들 때 추가) |
| Play 앱 서명 키 SHA-1 / 키 해시 | Play Console에 앱 등록 후 추가 |

### 1. Supabase
1. supabase.com › New project › Region **Northeast Asia (Seoul)**, DB 비밀번호는 비밀번호 관리자에 보관.
2. SQL Editor에 `supabase/migrations/20261204000000_init.sql` 전체 붙여넣고 실행. (CLI를 쓰면 `supabase link` 후 `supabase db push`)
3. Project Settings › API: Project URL, **publishable key**(또는 anon key)를 `.env.json`에. **service_role / secret 키는 절대 앱에 넣지 않는다.**
4. Authentication › URL Configuration › Redirect URLs에 `com.ejpro.todayset://login-callback` 추가.
5. Authentication › Providers에서 Google·Kakao(·Apple) 켜기 (아래 값 입력).

### 2. Google
1. Google Cloud Console › 프로젝트 생성 › OAuth 동의 화면 (외부, 앱 이름·지원 이메일).
2. 사용자 인증 정보 › OAuth 클라이언트 ID:
   - **웹 애플리케이션**: 승인된 리디렉션 URI에 Supabase 콜백 (`https://<ref>.supabase.co/auth/v1/callback`). 이 클라이언트 ID → `.env.json`의 `GOOGLE_WEB_CLIENT_ID`, Supabase › Google의 Client ID, Secret도 Supabase에.
   - **Android**: 패키지 `com.ejpro.todayset` + SHA-1. **디버그 키, 업로드 키, Play 앱 서명 키 세 개 각각** 등록해야 한다 (Play 배포본은 Play 서명 키로 서명됨 → 빠뜨리면 스토어 버전만 로그인 실패).
3. SHA-1 확인: `cd android; ./gradlew signingReport` 또는 Play Console › 앱 무결성 › 앱 서명.

### 3. 카카오
1. developers.kakao.com › 내 애플리케이션 › 앱 추가.
2. 앱 키: **네이티브 앱 키** → `.env.json`의 `KAKAO_NATIVE_APP_KEY`와 `android/local.properties`에 `kakao.nativeAppKey=...` (매니페스트의 `kakao<키>://oauth` 리다이렉트에 쓰임).
3. 플랫폼 › Android: 패키지명 `com.ejpro.todayset`, **키 해시** (디버그·업로드·Play 앱 서명 키 각각). 키 해시는 SHA-1을 Base64로 바꾼 값.
4. 카카오 로그인 › 활성화 ON, **OpenID Connect 활성화 ON** (꺼져 있으면 ID 토큰이 안 와서 로그인 불가).
5. 동의항목: 닉네임·프로필 사진. 이메일은 비즈 앱일 때만 가능 → 받지 않음.
6. 카카오 로그인 › Redirect URI에 Supabase 콜백 URL, 보안 › Client Secret 발급·활성화.
7. Supabase › Kakao: Client ID = **네이티브 앱 키** (위 함정 참고), Client Secret, "Allow users without an email" ON.

### 4. Apple (iOS 출시 때)
Apple Developer › Identifiers에서 Sign in with Apple 켜기, Services ID·키 발급 → Supabase › Apple. Xcode에 Sign in with Apple capability. 안드로이드 출시만 하면 미뤄도 된다.

### 5. 실행
```
copy .env.example.json .env.json   # 값 채우기 (.env.json은 git 제외)
flutter pub get
flutter run --dart-define-from-file=.env.json
flutter build appbundle --dart-define-from-file=.env.json
```

## 비용·제한 (Free 플랜)
- 월 활성 사용자 50,000명, DB 500MB, 전송량 5GB, 프로젝트 2개.
- **1주일 동안 요청이 없으면 프로젝트가 일시정지**된다. 개발 중엔 대시보드에서 복구하면 되고, 사용자가 생기면 문제없다. 출시 후엔 백업이 없는 Free 플랜 대신 Pro($25/월) 전환 시점을 정해 둔다.
- 운동 기록 1회 ≈ 수 KB → 500MB면 수만 명 × 수백 회 수준.

## 2단계 할 일
- [x] 로컬 스키마 4: `sync_outbox`, 마이그레이션 테스트
- [x] 동기화 엔진·컨트롤러·Supabase 원격 + 가짜 서버 테스트(`test/sync_test.dart`)
- [x] 로그아웃·계정 삭제 시 기기 DB 비우기
- [x] 첫 로그인 시 기존 로컬 기록 업로드
- [x] 건강정보 별도 동의 + `consents` 기록, 체중·부상 동기화 조건부
- [ ] 약관·처리방침 동의도 `consents`에 기록 (지금은 로그인 화면 문구만)
- [ ] 실기기 두 대로 동기화 확인
- [ ] 약관·처리방침 작성(수탁·국외 이전 포함), 웹 계정 삭제 안내 페이지
- [ ] 공식 로그인 버튼 자산으로 교체
- [ ] 실기기: 카카오톡 있음/없음, Google 계정 여러 개, 오프라인 시작, 토큰 만료 후 재시작
