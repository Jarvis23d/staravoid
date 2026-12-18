-- 일간 랭킹 + 역대 최고(일간 1위를 가장 많이 한 아이디)
-- accounts.sql 을 실행한 뒤에 SQL Editor 에서 통째로 실행. 여러 번 실행해도 됨.
-- (파일 이름은 예전 주간 랭킹 때 그대로)

-- 일간 랭킹: 매일 0시(한국 시간)에 새로 시작
-- 기록을 지우지 않고, "오늘 0시 이후 기록"만 보여줌 (지난 기록은 데이터베이스에 그대로 남음)
create or replace view public.best_scores with (security_invoker = true) as
  select distinct on (player) player as name, t, created_at
  from scores
  where player is not null
    and created_at >= (date_trunc('day', now() at time zone 'Asia/Seoul') at time zone 'Asia/Seoul') -- 오늘 0시(한국)
  order by player, t desc, created_at asc;

-- 예전에 만든 "역대 최고 기록" 뷰는 안 씀
drop view if exists public.top_score;

-- 역대 최고: 끝난 날마다 1위를 매기고, 일간 1위 횟수가 가장 많은 아이디 하나
-- 횟수가 같으면 1위 했던 날들 가운데 가장 오래 버틴 기록이 긴 사람 (기록이 길어도 1위 횟수가 적으면 못 이김)
drop view if exists public.hall_of_fame;
create view public.hall_of_fame with (security_invoker = true) as
  with daily_best as ( -- 날마다 아이디별 최고 기록 (같은 기록이면 먼저 세운 것)
    select distinct on (player, dy) player, dy, t, created_at
    from (select player, t, created_at, date_trunc('day', created_at at time zone 'Asia/Seoul') as dy
          from scores where player is not null) s
    where dy < date_trunc('day', now() at time zone 'Asia/Seoul') -- 오늘은 아직 안 끝났으니 빼기
    order by player, dy, t desc, created_at asc
  ), placed as (
    select player, t, row_number() over (partition by dy order by t desc, created_at asc) as place
    from daily_best
  )
  select player as name, count(*) as gold, max(t) as best -- best: 1위 했던 날들 가운데 가장 긴 기록
  from placed
  where place = 1
  group by player
  order by gold desc, best desc, player
  limit 1;
grant select on public.hall_of_fame to anon;

-- 최고 기록: 날짜 상관없이(오늘 포함) 가장 오래 버틴 기록 하나 (같으면 먼저 세운 것)
create or replace view public.best_record with (security_invoker = true) as
  select player as name, t
  from scores
  where player is not null
  order by t desc, created_at asc
  limit 1;
grant select on public.best_record to anon;
