# Cycle 1 — E1(H2) + E2(H1) 실행 패키지

> **상태: 미실행 (2026-12-12 기준).** 이 폴더에는 실행 계획과 빈 기록 양식만 있다. 실험 결과나 참여자 데이터는 없다. 실행 후 실제 데이터만 채우고, 결과는 `docs/prd/11-bml-log.md`에 Cycle 1로 옮긴다.

## 검증 대상

| 실험 | 가설 (01 §3 인용 요약) | 주 지표 | 통과 ≥ | 실패 < | 회색 지대 |
|---|---|---|---|---|---|
| E1 | H2: 참여자가 실제 이동 1회 내내 위치 공유를 유지한다 | M3 위치 공유 유지율 | 70% | 50% | 안내 변경 후 1회 재실험, 2회 연속이면 P1 |
| E1 | H2 (보조) | M2 방 참여 완료율 | 80% (5명 중 4명) | 60% | 참여 단계 축소 후 재실험 |
| E1 | H2 (보조) | M4 확인 부담 감소 자가보고율 | 60% (5명 중 3명) | 40% | 정성 원인 분류 |
| E2 | H1: 그룹 이동 경험자가 위치 확인을 위해 정차·전화한 경험을 말한다 | M1 문제 경험률 | 60% | 40% | 세그먼트 분리 후 5명 추가 |

임계값 출처: `docs/prd/06-experiment-plan.md` §3. 실험 시작 후 임계값을 바꾸지 않는다.

## 순서와 체크리스트

1. [ ] MVP In 기능 구현 (`docs/prd/03-solution-and-mvp.md` §3) — 예정 2026-12-14~
2. [ ] 기기 실측 — [device-check.md](device-check.md) (가설 검증 데이터 아님)
3. [ ] 참여자 섭외 5명 (최소 3명), 참여 동의 수집 — 현재 확보 0명
4. [ ] GitHub Issue 등록 (`.github/ISSUE_TEMPLATE/experiment.md`, 라벨 `experiment`)
5. [ ] 실험 전날: Supabase 프로젝트 활성 상태와 배포 URL 확인 (R7)
6. [ ] 출발 전 E2 인터뷰 — [interview-script.md](interview-script.md)
7. [ ] 30분 이상 실제 그룹 이동 1회 (주행 중 조작 금지 안내)
8. [ ] 이동 직후 설문 — [post-ride-survey.md](post-ride-survey.md)
9. [ ] M2·M3 집계 — [metrics-queries.sql](metrics-queries.sql)
10. [ ] [results-template.csv](results-template.csv)에 참여자별 결과 기록
11. [ ] 06 §3 기준으로 판단 → `11-bml-log.md` Cycle 1 작성

## 측정 실패(결론 보류) 조건

- 참여자 3명 미만, 이동 20분 미만, `location_shared` 또는 `ride_ended` 이벤트 누락
- 이때는 Persevere나 Pivot으로 판단하지 않고 재설계·재실행한다.

## 소규모 표본 주의

N=5에서는 1명이 20%p다. 통계적 유의성을 주장하지 않으며, 수치와 함께 정성 피드백(중단 이유, 불편, 기존 방식 대비 차이)을 반드시 기록한다.
