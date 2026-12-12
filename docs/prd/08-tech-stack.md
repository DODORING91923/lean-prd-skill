# 08. 기술 스택

| 제품 | 버전 | 최종 수정 | 관련 가설 |
|---|---|---|---|
| GROUP RIDE | 0.1 | 2026-12-12 | 전체 |

선택 원칙: ① 2주 내 첫 사용자 도달 ② 분석 이벤트 심기 쉬움 ③ Feature Flag 가능 ④ 팀이 이미 아는 것 ⑤ 무료/종량제 시작

> 현재 사용·검토 중인 기술 (사용자 제공): Kakao Map, Kakao Login, Supabase, MapLibre, OpenFreeMap, 모바일 웹. Stage 1 코드의 프론트엔드 프레임워크와 배포처는 **미확인**이다. 가격·한도는 아래 공식 페이지에서 **2026-12-12에 확인**했다.

## 1. 아키텍처 개요

```mermaid
flowchart LR
  U[참여자 모바일 브라우저<br/>Geolocation + Wake Lock] --> FE[모바일 웹<br/>Stage 1 프레임워크]
  FE --> MAP[지도 SDK<br/>Kakao Maps JS 잠정]
  FE <-->|위치 실시간| RT[Supabase Realtime<br/>방 채널]
  FE --> DB[(Supabase Postgres<br/>방·참여자·이벤트·30초 샘플 위치)]
  FE -. 이벤트 .-> DB
  GF[Google Forms<br/>이동 후 설문] --> SH[스프레드시트<br/>M1·M4·M5 집계]
  DB --> SQL[SQL 집계<br/>M2·M3·M6·M7]
```

## 2. 계층별 스택

| 계층 | 선택 | 선택 근거 (MVP 관점) | 검토한 대안 | 월 비용 (예상) | 리스크 / 전환 조건 |
|---|---|---|---|---|---|
| 프론트엔드 | 모바일 웹 (Stage 1 코드의 프레임워크 유지, 프레임워크명 미확인) + 지도: Kakao Maps JavaScript SDK (잠정) | ④ 이미 진행 중인 코드 재사용, ① 설치 없이 링크로 참여 가능. Kakao 지도는 국내 사용자에게 익숙하다 (가정) | MapLibre GL + OpenFreeMap: 키·가입 불필요, 공개 인스턴스 무제한, 상업 이용 가능. 국내 도로·POI 표기 품질 비교는 미확인이라 보류 | Kakao 지도 Web SDK 무료 일 300,000건, 초과 0.1원/건. 무료 쿼터는 개발자 계정에서 처음 활성화한 앱에만 적용 (https://developers.kakao.com/docs/ko/getting-started/quota, 2026-12-12 확인). OpenFreeMap 0원, 출처 표기 필수 (https://openfreemap.org/, 2026-12-12 확인) | 무료 쿼터 적용 조건을 만족하지 못하거나, 실측에서 국내 표기 차이가 문제없으면 MapLibre + OpenFreeMap으로 전환 |
| 백엔드 / API | Supabase Realtime (방 단위 채널로 위치 브로드캐스트) | 백엔드 인력 0, Supabase를 이미 사용 중 (④), 별도 서버 불필요 (①) | 자체 WebSocket 서버(Node): 운영 부담. Firebase Realtime DB: 이미 Supabase를 써서 이중화 | Free $0: Realtime 동시 접속 최대 200, 메시지 월 200만 건 포함. Pro는 $25/월부터 (https://supabase.com/pricing, 2026-12-12 확인) | 메시지 집계 방식(수신자별 계산 여부)은 미확인이라 E1 후 사용량 화면으로 확인. 월 한도 50% 도달 시 전송 간격을 늘리거나 Pro 검토 |
| 데이터 | Supabase Postgres (방, 참여자, 분석 이벤트, 30초 샘플 위치) | ② SQL로 M2·M3·M6·M7을 바로 집계 | Firestore: 코호트·구간 집계 쿼리에 불리 | Free: DB 500 MB, 비활동 1주 후 프로젝트 일시중지 (https://supabase.com/pricing, 2026-12-12 확인) | 실험 전날 프로젝트 활성 상태 확인 (R7). 용량 400 MB 도달 시 원시 위치 보관 기간 단축 |
| 인증 | MS0~MS1: 익명 세션 (Supabase Auth 익명 로그인, 적용 가능 여부는 구현 시 문서로 재확인) / MS2: Kakao Login | ① 가입 없이 링크로 참여해야 M2 마찰이 최소 | Kakao Login을 MS0부터: 참여 단계가 늘어 M2를 왜곡 | Supabase Free 플랜 MAU 50,000 포함 (https://supabase.com/pricing, 2026-12-12 확인). Kakao Login 비용은 미확인 | 링크 유출로 외부인 참여가 1건이라도 발생하면 방 비밀번호 추가. M6 측정이 필요한 MS2에서 Kakao Login 도입 |
| 호스팅 / 배포 | Vercel Hobby (잠정, 현재 배포처 미확인) | ① Git 연동 자동 배포, HTTPS 기본 제공 (브라우저 위치 API는 HTTPS 필요) | Netlify, Cloudflare Pages: 기능은 유사. 기존 배포처가 있으면 그것을 유지 (④) | Hobby $0/월, Pro $20/월 (https://vercel.com/pricing, 2026-12-12 확인). Hobby의 상업적 이용 제한은 가격 페이지에 명시가 없어 약관 확인 필요 (미확인) | 유료화나 상업 운영 전에 약관 확인 후 Pro나 다른 호스팅으로 전환 |
| 분석 · 실험 | MS0~MS1: Supabase 이벤트 테이블 + SQL, Google Forms 설문 / MS2~: PostHog 검토 | ② 도구를 추가하지 않고 N=5 측정 가능 (①) | PostHog를 MS0부터: 설정 시간 대비 N=5에서 이득이 작음. GA4: 제품 내 이벤트 분석에 부적합 | Supabase 플랜에 포함. Google Forms 비용은 공식 확인 안 함 (미확인). PostHog 무료: 월 이벤트 1,000,000건, Feature Flag 요청 1,000,000건 (https://posthog.com/pricing, 2026-12-12 확인) | 참여자 20명 초과 또는 코호트·Feature Flag가 필요해지면(MS2) PostHog 도입 |
| CI/CD | GitHub Actions (`validate_prd.py` 워크플로우) + 호스팅 Git 연동 배포 | 저장소에 PRD 검증 워크플로우가 이미 있음 (④) | 수동 배포: 실험 중 빠른 수정에 불리 | GitHub Actions 무료 한도는 공식 확인 안 함 (미확인). 공개 저장소면 비용 영향이 작을 것으로 가정 | 빌드·실행 시간 한도 문제가 생기면 재검토 |
| 위치 (도메인) | 브라우저 Geolocation API 위치 감시 + Screen Wake Lock API + Page Visibility API | 추가 비용·설치 없이 MS0 가능 (①⑤). 화면 숨김 이벤트로 M3 실패 원인을 진단 (②) | 네이티브 백그라운드 위치(Expo 등): 스토어 심사·구현 기간이 2주 사이클을 넘음 | 0원 (브라우저 내장) | 백그라운드 전환 때문에 M3 < 50% (T1)이면 P2 Platform Pivot에서 네이티브 앱 검토 |

### ADR-1: MS0~MS1은 네이티브 앱이 아니라 모바일 웹
- 상황: 가장 위험한 가설 H2는 위치 공유 유지 여부를 묻는다. 모바일 웹은 백그라운드 위치에 제약이 있을 수 있지만(기기별 미확인), 사용자는 이미 모바일 웹으로 개발 중이다.
- 결정: MS0는 모바일 웹 + Wake Lock + 거치 안내로 실험하고, 화면 숨김 이벤트로 실패 원인을 분리 측정한다.
- 결과: 스토어 심사와 네이티브 재작성 비용을 피한다. 대신 M3가 플랫폼 제약 때문에 낮게 나올 위험을 감수한다.
- 되돌릴 조건: T1 (M3 < 50%이고 미공유 시간 중 화면 숨김 비중 ≥ 50%) → P2

### ADR-2: 실시간 위치는 Realtime 채널로 전송하고, DB에는 30초 샘플만 저장
- 상황: 모든 위치 업데이트를 DB에 쓰면 무료 용량과 쓰기 부담이 커진다.
- 결정: 화면 표시는 Realtime 채널 메시지로 처리하고, 분석용 위치와 `location_shared` 이벤트는 참여자당 30초에 1회만 저장한다.
- 결과: M3는 60초 구간 기준으로 계산할 수 있다. 정밀한 경로 다시보기는 불가능해진다 (Out 기능이라 수용).
- 되돌릴 조건: 경로 다시보기 요청이 2건 이상이거나, M3 계산에 30초 샘플이 부족하다고 판단될 때

### ADR-3: 지도 SDK는 Kakao Maps JS로 잠정 결정
- 상황: Kakao Map과 MapLibre+OpenFreeMap을 모두 검토했다. Stage 1에서 실제 쓰는 쪽이 어느 것인지는 미확인이다.
- 결정: Stage 1에서 이미 동작하는 SDK를 우선 유지한다(④). 둘 다 동작하면 Kakao Maps JS를 쓴다.
- 결과: 무료 쿼터(일 300,000건)는 MVP 규모에서 충분할 것으로 본다. 쿼터 적용 조건(첫 활성화 앱)은 계정에서 확인해야 한다.
- 되돌릴 조건: 쿼터 조건 불충족이나 키 발급 문제가 생기면 MapLibre + OpenFreeMap으로 전환 (출처 표기 필수)

## 3. 분석 · 실험 · Feature Flag

- 이벤트 수집: Supabase 이벤트 테이블. `04-requirements.md` §3 이벤트 표 기준 (MS0 7종, MS1 2종 추가)
- Feature Flag: MS0~MS1은 사용하지 않는다 (N ≤ 10, 전원 같은 버전). MS2부터 PostHog Feature Flag로 신규 기능을 참여자 일부(예: 50%)에만 노출하는 방안을 검토한다
- 일일 지표 수집: 현재 `metrics.yml` 워크플로우는 없다 (미작성). MS2에서 GitHub Actions로 일일 SQL 집계와 임계값 미달 시 Issue 생성을 검토한다
- 코호트: 첫 방 생성·첫 참여 주차 기준. 리텐션 창은 14일(M6), 28일(M7)

## 4. 지금 하지 않을 것

| 하지 않을 것 | 다시 검토할 조건 |
|---|---|
| 네이티브 앱 (iOS·Android 스토어) | T1 발동 (M3 < 50%이고 화면 숨김 비중 ≥ 50%) → P2 |
| 앱 내 재경로 안내 (길찾기 API 연동) | MS1에서 외부 길찾기 링크가 "도움됨" 응답 60% 이상을 받고, 사용자가 앱 내 안내를 요청할 때 |
| 자체 WebSocket·위치 서버 | Supabase Realtime 동시 접속이나 월 메시지 한도의 80%에 도달할 때 |
| PostHog 등 별도 분석 도구 | 참여자 20명 초과, 또는 코호트·Feature Flag가 필요한 MS2 |
| 위치 이력 장기 보관과 경로 다시보기 | 사용자 요청 2건 이상, 그리고 위치정보 법적 요건 확인 후 |
| 다국어 지원 | 국내 세그먼트에서 H4(리텐션) 통과 후 |
