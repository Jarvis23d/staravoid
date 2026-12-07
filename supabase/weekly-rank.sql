-- 주간 랭킹 + 역대 최고(주간 1위를 가장 많이 한 아이디)
-- accounts.sql 을 실행한 뒤에 SQL Editor 에서 통째로 실행. 여러 번 실행해도 됨.

-- 주간 랭킹: 매주 월요일 0시(한국 시간)에 새로 시작
-- 기록을 지우지 않고, "이번 주 월요일 0시 이후 기록"만 보여줌 (지난 기록은 데이터베이스에 그대로 남음)
create or replace view public.best_scores with (security_invoker = true) as
  select distinct on (player) player as name, t, created_at
  from scores
  where player is not null
    and created_at >= (date_trunc('week', now() at time zone 'Asia/Seoul') at time zone 'Asia/Seoul') -- 이번 주 월요일 0시(한국)
  order by player, t desc, created_at asc;

-- 예전에 만든 "역대 최고 기록" 뷰는 안 씀
drop view if exists public.top_score;

-- 역대 최고: 끝난 주마다 1·2·3위를 매기고, 1위 횟수가 가장 많은 아이디 하나 (같으면 2위 횟수, 3위 횟수 순)
create or replace view public.hall_of_fame with (security_invoker = true) as
  with weekly_best as ( -- 주마다 아이디별 최고 기록 (같은 기록이면 먼저 세운 것)
    select distinct on (player, wk) player, wk, t, created_at
    from (select player, t, created_at, date_trunc('week', created_at at time zone 'Asia/Seoul') as wk
          from scores where player is not null) s
    where wk < date_trunc('week', now() at time zone 'Asia/Seoul') -- 이번 주는 아직 안 끝났으니 빼기
    order by player, wk, t desc, created_at asc
  ), placed as (
    select player, row_number() over (partition by wk order by t desc, created_at asc) as place
    from weekly_best
  )
  select player as name,
         count(*) filter (where place = 1) as gold,
         count(*) filter (where place = 2) as silver,
         count(*) filter (where place = 3) as bronze
  from placed
  where place <= 3
  group by player
  order by gold desc, silver desc, bronze desc, player
  limit 1;
grant select on public.hall_of_fame to anon;
