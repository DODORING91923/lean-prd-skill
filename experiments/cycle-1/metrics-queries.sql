-- E1 지표 집계 쿼리 (M2, M3) — 상태: 미실행
-- 가정한 스키마: analytics_events(event_name text, room_id text, member_id text, anon_id text,
--                                 props jsonb, created_at timestamptz)
-- 실제 Stage 2 스키마는 미확인이다. 구현 후 테이블·컬럼 이름을 맞춰 수정한다.
-- 이벤트 이름은 docs/prd/05-metrics.md §4와 같다.

-- 실험 대상 방
-- \set room '...'

-- M2 방 참여 완료율 = location_shared가 1건 이상인 사용자 / invite_opened 고유 사용자
-- (참여 전 anon_id와 참여 후 member_id를 같은 익명 세션 ID로 쓴다고 가정)
WITH opened AS (
  SELECT DISTINCT anon_id AS uid FROM analytics_events
  WHERE event_name = 'invite_opened' AND room_id = :'room'
), shared AS (
  SELECT DISTINCT member_id AS uid FROM analytics_events
  WHERE event_name = 'location_shared' AND room_id = :'room'
)
SELECT count(shared.uid)::float / NULLIF(count(opened.uid), 0) AS m2
FROM opened LEFT JOIN shared USING (uid);

-- M3 위치 공유 유지율
-- 참여자별 커버리지 = room_joined ~ ride_ended 사이 60초 구간 중 location_shared가 있는 구간 비율
WITH ended AS (
  SELECT min(created_at) AS t_end FROM analytics_events
  WHERE event_name = 'ride_ended' AND room_id = :'room'
), joined AS (
  SELECT member_id, min(created_at) AS t_join FROM analytics_events
  WHERE event_name = 'room_joined' AND room_id = :'room' GROUP BY member_id
), windows AS (
  SELECT j.member_id, gs AS w_start
  FROM joined j, ended e,
       generate_series(j.t_join, e.t_end - interval '60 seconds', interval '60 seconds') AS gs
), covered AS (
  SELECT w.member_id, w.w_start,
         EXISTS (
           SELECT 1 FROM analytics_events a
           WHERE a.event_name = 'location_shared' AND a.room_id = :'room'
             AND a.member_id = w.member_id
             AND a.created_at >= w.w_start AND a.created_at < w.w_start + interval '60 seconds'
         ) AS has_loc
  FROM windows w
), per_member AS (
  SELECT member_id, avg(has_loc::int) AS coverage FROM covered GROUP BY member_id
)
SELECT avg(coverage) AS m3, json_agg(json_build_object('member', member_id, 'coverage', coverage)) AS detail
FROM per_member;

-- T1 진단: 참여자별 화면 숨김(hidden) 누적 시간은 app_visibility_changed의
-- hidden → visible 쌍으로 계산한다. 미공유 구간 대비 hidden 비중 ≥ 50%면 T1 후보.
