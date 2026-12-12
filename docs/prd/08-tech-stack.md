# 08. 기술 스택

| 제품 | 버전 | 최종 수정 | 관련 가설 |
|---|---|---|---|
| GROUP RIDE | 0.2 | 2026-12-12 | 전체 |

선택 원칙: ① 2주 내 첫 사용자 도달 ② 분석 이벤트 심기 쉬움 ③ Feature Flag 가능 ④ 팀이 이미 아는 것 ⑤ 무료/종량제 시작

> v0.2: 아래 내용은 **코드 조사(2026-12-12)로 확인한 실제 구현**이다. 조사 대상은 로컬 사본 `OneDrive/Desktop/map(1126)/group-ride`이며, git 이력이 없어 Netlify 배포본과 같은지는 확인 불가다. v0.1의 잠정 결정(Vercel, Kakao Maps JS, Realtime Broadcast)은 실제와 달라 고쳤다. 가격·한도는 공식 페이지에서 **2026-12-12에 확인**한 것만 적고, 확인하지 않은 것은 "미확인"으로 둔다.

## 1. 아키텍처 개요

```mermaid
flowchart LR
  U[참여자 모바일 브라우저 / PWA<br/>watchPosition + Wake Lock] --> FE[React 19 + Vite 7<br/>Netlify 테스트 배포]
  FE --> MAP[MapLibre GL<br/>OpenFreeMap 타일]
  FE --> RT[OSRM 공개 서버<br/>길찾기]
  FE --> GEO[Nominatim · Photon<br/>장소 검색]
  FE -->|RPC upsert_my_location| DB[(Supabase Postgres<br/>live_locations 최신값 덮어쓰기)]
  DB -->|postgres_changes 구독 + 20초 폴링| FE
  FE -. 선택: Kakao 검색·길찾기 .-> EF[Supabase Edge Function kakao]
  ADM[관리자 화면] -->|공공데이터 CSV·정밀도로지도 수동 업로드| DB
```

분석 이벤트 수집 경로는 **없다 (미구현)**.

## 2. 계층별 스택

| 계층 | 선택 | 선택 근거 (MVP 관점) | 검토한 대안 | 월 비용 (예상) | 리스크 / 전환 조건 |
|---|---|---|---|---|---|
| 프론트엔드 | React 19 + Vite 7 + TypeScript + Tailwind 3, 모바일 웹/PWA (`manifest.webmanifest`, standalone, **서비스 워커 없음**). 지도: MapLibre GL 5 + OpenFreeMap 스타일 (`tiles.openfreemap.org/styles/liberty`, 환경변수로 교체 가능) | ① 설치 없이 브라우저로 사용 ④ 이미 구현됨 | Kakao Maps JS (v0.1 잠정안): 실제로는 쓰지 않음. 네이티브 앱: 스토어 심사·재작성 비용 | OpenFreeMap 0원, 출처 표기 필수, 상업 이용 가능, SLA 없음 (https://openfreemap.org/, 2026-12-12 확인) | 공개 타일 서버 중단·정책 변경 시 스타일 URL 교체 (R13). 서비스 워커가 없어 백그라운드·오프라인 동작 없음 |
| 백엔드 / API | Supabase RPC (security definer 함수, 예: `upsert_my_location`, `join_group`, `end_group`) + Realtime `postgres_changes` 구독 + 폴링(실시간 20초, 오프라인 4초). 선택: Edge Function `kakao` | 백엔드 서버 없이 권한 검사를 DB 함수로 처리 | 자체 WebSocket 서버: 운영 부담. Realtime Broadcast(v0.1 잠정안): 실제로는 쓰지 않음 | Supabase Free $0: Realtime 동시 접속 200, 메시지 월 200만 건, Pro는 $25/월부터 (https://supabase.com/pricing, 2026-12-12 확인) | 프로젝트가 1주 비활동 시 일시중지 (R7). 메시지 과금이 변경 이벤트 단위로 어떻게 세어지는지는 미확인 |
| 데이터 | Supabase Postgres: `live_locations`(참여자당 최신 위치 덮어쓰기), `member_routes`, `convoy_trail`(선두 위치 점), `course_stops`, `rides`, 안전 정보 표(`speed_cameras`, `safety_zones`, `lane_hints` 등) | SQL로 권한·규칙을 시험 가능 (DB 테스트 파일 9개) | Firestore: 집계 불리 | Free: DB 500 MB, 비활동 1주 후 일시중지 (https://supabase.com/pricing, 2026-12-12 확인) | **시각별 위치 기록이 없어 M3 계산 불가** (ADR-2). `convoy_trail`이 방 종료 후 남음 (R14) |
| 인증 | Supabase Auth 이메일·비밀번호 (필수). Kakao 로그인은 선택 (`VITE_KAKAO_LOGIN`) | 모든 RPC가 로그인 사용자를 요구해 권한 경계가 단순 | 익명 참여 (v0.1 가정): 실제로는 없음 | Supabase Free 플랜 MAU 50,000 포함 (https://supabase.com/pricing, 2026-12-12 확인). Kakao 로그인 비용 미확인 | 가입 마찰로 M2가 낮으면 초대 코드 자동 입력 링크나 Kakao 로그인 활성화 검토. 배포 환경의 Kakao 활성화 여부 확인 불가 |
| 호스팅 / 배포 | Netlify 테스트 배포 (사용자 전달). 저장소에 `netlify.toml` 없음, README에 Netlify 빌드 언급 | 이미 배포 중 (④) | Vercel (v0.1 잠정안): 쓰지 않음 | **미확인** (Netlify 요금·사용 한도는 공식 페이지에서 확인하지 않음) | 요금·한도 확인 후 결정. 실험 중 재배포 금지(버전 고정) |
| 분석 · 실험 | **없음 (미구현)**. 계획: Supabase 분석 기록 테이블(좌표 미저장) + SQL, 설문은 Google Forms | 측정 장치 없이는 M2 자동 측정·M3 계산 불가 | PostHog: 참여자 20명 초과 또는 코호트 필요 시(MS2) 검토 | PostHog 무료: 월 이벤트 1,000,000건, Feature Flag 요청 1,000,000건 (https://posthog.com/pricing, 2026-12-12 확인). Google Forms 비용 미확인 | 측정 장치 구현이 H2 이동 환경 검증의 전제 조건 |
| CI/CD | GROUP RIDE 코드: 조사한 로컬 사본에 git 이력·CI 설정 없음. PRD 저장소: GitHub Actions `validate_prd.py` | DB 테스트는 `supabase/tests/run_local.sh`로 로컬 PostgreSQL에서 수동 실행 | 자동 CI: 미도입 | GitHub Actions 무료 한도 미확인 | 코드 저장소 버전 관리가 없으면 실험한 버전을 특정할 수 없음 (R16) |
| 위치 (도메인) | 브라우저 Geolocation `watchPosition`(최소 1.2초 간격 전송) + Screen Wake Lock(앱 복귀 시 재요청) + Page Visibility(10초 이상 이탈 후 복귀 시 안내) | 추가 비용·설치 없음 (①⑤) | 네이티브 백그라운드 위치: 화면 켜짐 모듈이 앱 전환을 고려한 구조(`setScreenAwake`) | 0원 (브라우저 내장) | 백그라운드 전송 불가로 M3 < 50% (T1)이면 P2. 기기별 지속 여부 미검증 |
| 길찾기 · 장소 검색 (도메인) | OSRM 공개 서버 `routing.openstreetmap.de` (자동차·도보, 오토바이 URL은 환경변수), 장소 검색 Nominatim·Photon 공개 서버. 선택: Kakao 길찾기·검색 (`VITE_ROUTER=kakao`) | 키 없이 시작 (⑤). 재탐색 간격 최소 8초 (코드 주석: "공개 서버 사용 규칙: 초당 1회 이하") | Kakao 길찾기: 선택 기능으로 구현됨. Kakao 지도 SDK 무료 쿼터 일 300,000건 (https://developers.kakao.com/docs/ko/getting-started/quota, 2026-12-12 확인) | 0원으로 추정되나 **사용 정책·한도 미확인** (공식 페이지 확인 안 함) | 공개 서버 사용 정책 위반·중단 시 길찾기·검색 불가 (R13) → 자체 호스팅 또는 Kakao 전환 |
| 안전 정보 데이터 (도메인) | 국토정보플랫폼 정밀도로지도, 경찰청 무인교통단속카메라 표준데이터, 전국어린이·노인장애인보호구역 표준데이터, 한국도로교통공단 교통사고다발지역 표준데이터 (마이그레이션 주석 기준) + 사용자 신고 | 공공데이터로 시작 | 상용 안전 정보 API: 검토 안 함 | 미확인 | 관리자 수동 업로드, 자동 갱신 없음, 실제 도로와 일치 검증 없음 (R11) |

### ADR-1: MS0~MS1은 네이티브 앱이 아니라 모바일 웹/PWA
- 상황: 가장 위험한 가설 H2는 위치 공유 유지 여부를 묻는다. 모바일 웹은 백그라운드 위치에 제약이 있을 수 있다. 코드도 앱을 벗어나면 공유가 멈춘다고 가정하고 복귀 시 안내를 띄운다. 기기별 동작은 미검증이다.
- 결정: 모바일 웹/PWA(서비스 워커 없음) + Wake Lock + 복귀 안내로 유지한다. 실패 원인을 나누려면 화면 숨김 기록(`app_visibility_changed`, 미구현)이 필요하다.
- 결과: 스토어 심사와 네이티브 재작성 비용을 피한다. M3가 플랫폼 제약 때문에 낮게 나올 위험을 감수한다.
- 되돌릴 조건: T1 (M3 < 50%이고 미공유 시간 중 화면 숨김 비중 ≥ 50%) → P2

### ADR-2: 위치는 최신값 덮어쓰기로 저장 (실제 구현) — 측정 공백
- 상황 (v0.1 잠정안과 다름): v0.1은 "Realtime 채널 전송 + DB에 30초 샘플 저장"을 계획했다. 실제 코드는 `upsert_my_location`이 `live_locations`의 참여자 행을 덮어쓰고, 화면은 `postgres_changes` 구독과 폴링으로 갱신한다. 시각별 기록은 없다.
- 결정 (현재 상태 유지 + 측정 장치 추가 예정): 화면 표시 구조는 그대로 두고, 측정용으로 **참여자별 위치 수신 시각 기록(좌표 미저장)**을 별도로 추가한다 (`04-requirements.md` FR9, 미구현).
- 결과: 좌표를 쌓지 않아 개인정보 부담이 작다. 대신 **현재 M3를 계산할 수 없다.**
- 되돌릴 조건: 측정 장치로 M3를 계산하지 못하면 설계를 다시 검토한다. 좌표 이력이 필요한 기능(경로 다시보기)은 법적 요건 확인 전까지 만들지 않는다.

### ADR-3: 지도는 MapLibre + OpenFreeMap (실제 결정)
- 상황: v0.1은 Kakao Maps JS를 잠정안으로 적었으나, 실제 구현은 MapLibre GL + OpenFreeMap이다 (`src/lib/mapConfig.ts`).
- 결정: MapLibre + OpenFreeMap을 유지한다. 스타일 URL은 환경변수(`VITE_MAP_STYLE_URL`)로 바꿀 수 있다. Kakao는 길찾기·장소 검색에만 선택적으로 쓴다.
- 결과: 지도 키와 쿼터 없이 시작한다. 출처 표기 의무가 있다. 국내 도로·POI 표기 품질은 미검증이다.
- 되돌릴 조건: 공개 타일 서버 중단·정책 변경, 또는 국내 표기 품질 문제가 실험에서 반복 보고되면 다른 타일 서버나 Kakao 지도로 전환

## 3. 분석 · 실험 · Feature Flag

- 이벤트 수집: **미구현**. 계획은 `04-requirements.md` §3 이벤트 표(10종, 좌표 없음)
- E1(정차 사용성 실험)은 진행자 관찰 기록지와 Google Forms 설문으로 측정한다
- Feature Flag: 없음. 환경변수(`VITE_KAKAO_LOGIN`, `VITE_ROUTER` 등)로 기능을 켜고 끈다. 사용자 일부에게만 노출하는 기능은 없다
- 일일 지표 수집: 없음 (`metrics.yml` 미작성)
- 코호트: 첫 방 생성·첫 입장 주차 기준 (측정 장치 구현 후)

## 4. 지금 하지 않을 것

| 하지 않을 것 | 다시 검토할 조건 |
|---|---|
| 네이티브 앱 (iOS·Android 스토어) | T1 발동 (M3 < 50%이고 화면 숨김 비중 ≥ 50%) → P2 |
| 서비스 워커 기반 오프라인·백그라운드 처리 | 측정 장치로 화면 숨김 중 공유 중단이 확인되고, 웹 기술로 개선 가능한지 확인될 때 |
| 원시 좌표 이력 저장과 경로 다시보기 | 사용자 요청 2건 이상, 그리고 위치정보 법적 요건 확인 후 |
| 길찾기·검색 서버 자체 호스팅 | 공개 서버 사용 정책 위반 우려나 중단이 확인될 때 |
| PostHog 등 별도 분석 도구 | 참여자 20명 초과, 또는 코호트·Feature Flag가 필요한 MS2 |
| 다국어 지원 | 국내 세그먼트에서 H4(리텐션) 통과 후 |
