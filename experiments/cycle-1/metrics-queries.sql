-- =============================================================================
-- 지표 집계 쿼리 (M2, M3) — 계획 단계, 현재 실행 불가
--
-- 상태 (2026-12-12 코드 조사):
--   * 아래 쿼리가 전제하는 analytics_events 테이블은 GROUP RIDE 코드에 없다 (미구현).
--   * location_shared, app_visibility_changed, ride_ended 등 분석 이벤트도 구현되어 있지 않다.
--   * 실제 위치 테이블 public.live_locations 는 (group_id, user_id)당 최신 위치 1행을
--     덮어쓰는 구조라 시각별 기록이 없다 → M3 를 계산할 수 없다.
--   * public.convoy_trail 은 "같이 달리기" 방 선두 1명의 위치 점(약 50m 간격, 최근 400점)만
--     남기므로 전체 참여자의 공유 유지율(M3) 계산에 쓸 수 없다.
--   * 따라서 E1(정차 사용성 실험)의 M2 는 진행자 관찰 기록(device-check.md)으로 집계하고,
--     M3 는 "판정 불가"로 기록한다.
--
-- 이 파일은 측정 장치(docs/prd/04-requirements.md FR9)를 구현한 뒤 쓸 계획 쿼리다.
-- 계획한 테이블 (미구현, 좌표를 저장하지 않는다):
--   analytics_events(event_name text, room_id uuid, user_id uuid,
--                    props jsonb,       -- accuracy_m, visibility, transport 등. 위도·경도 금지
--                    created_at timestamptz)
-- 이벤트 이름은 docs/prd/05-metrics.md §4 와 같다.
-- 보관: 실험 분석 후 삭제 정책을 정해 함께 구현한다 (04 §3).
-- =============================================================================

-- \set room '...'

-- M2 방 참여 완료율 (측정 장치 구현 후)
-- = 초대 코드 조회에 성공한 사용자 중 location_shared 가 1건 이상인 사용자 비율
-- 주의: 실제 퍼널의 첫 단계는 "초대 코드를 받은 사람"이다. 코드를 받고 로그인·조회 전에 이탈한
--       사람은 이벤트로 잡히지 않으므로, E1 에서는 진행자 관찰 기록을 기준으로 삼는다.
WITH checked AS (
  SELECT DISTINCT user_id AS uid FROM analytics_events
  WHERE event_name = 'invite_code_checked' AND room_id = :'room'
), shared AS (
  SELECT DISTINCT user_id AS uid FROM analytics_events
  WHERE event_name = 'location_shared' AND room_id = :'room'
)
SELECT count(shared.uid)::float / NULLIF(count(checked.uid), 0) AS m2_event_based
FROM checked LEFT JOIN shared USING (uid);

-- M3 위치 공유 유지율 (측정 장치 구현 + 실제 이동 환경에서만 의미 있음)
-- 참여자별 커버리지 = room_joined ~ ride_ended 사이 60초 구간 중 location_shared 가 있는 구간 비율
WITH ended AS (
  SELECT min(created_at) AS t_end FROM analytics_events
  WHERE event_name = 'ride_ended' AND room_id = :'room'
), joined AS (
  SELECT user_id, min(created_at) AS t_join FROM analytics_events
  WHERE event_name = 'room_joined' AND room_id = :'room' GROUP BY user_id
), windows AS (
  SELECT j.user_id, gs AS w_start
  FROM joined j, ended e,
       generate_series(j.t_join, e.t_end - interval '60 seconds', interval '60 seconds') AS gs
), covered AS (
  SELECT w.user_id, w.w_start,
         EXISTS (
           SELECT 1 FROM analytics_events a
           WHERE a.event_name = 'location_shared' AND a.room_id = :'room'
             AND a.user_id = w.user_id
             AND a.created_at >= w.w_start AND a.created_at < w.w_start + interval '60 seconds'
         ) AS has_loc
  FROM windows w
), per_member AS (
  SELECT user_id, avg(has_loc::int) AS coverage FROM covered GROUP BY user_id
)
SELECT avg(coverage) AS m3, json_agg(json_build_object('member', user_id, 'coverage', coverage)) AS detail
FROM per_member;

-- T1 진단 (측정 장치 구현 후): 참여자별 화면 숨김(hidden) 누적 시간은 app_visibility_changed 의
-- hidden → visible 쌍으로 계산한다. 미공유 구간 대비 hidden 비중 ≥ 50% 면 T1 후보.
