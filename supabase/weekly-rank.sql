-- 주간 랭킹: 매주 월요일 0시(한국 시간)에 랭킹이 새로 시작됨
-- 기록을 지우지 않고, 랭킹에 "이번 주 월요일 0시 이후 기록"만 보여줌 (지난 기록은 데이터베이스에 그대로 남음)
-- accounts.sql 을 실행한 뒤에 SQL Editor 에서 한 번 실행
create or replace view public.best_scores with (security_invoker = true) as
  select distinct on (player) player as name, t, created_at
  from scores
  where player is not null
    and created_at >= (date_trunc('week', now() at time zone 'Asia/Seoul') at time zone 'Asia/Seoul') -- 이번 주 월요일 0시(한국)
  order by player, t desc, created_at asc;

-- 역대 1위: 주간 초기화와 상관없이 지금까지 가장 오래 버틴 기록 하나 (같으면 먼저 세운 것)
create or replace view public.top_score with (security_invoker = true) as
  select player as name, t
  from scores
  where player is not null
  order by t desc, created_at asc
  limit 1;
grant select on public.top_score to anon;
