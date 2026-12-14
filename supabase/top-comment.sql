-- 이번 주 1위 한마디: 지금 주간 1위인 아이디만 한마디(40자까지)를 남길 수 있고, 랭킹 1위 줄 밑에 보임
-- SQL Editor 에서 통째로 실행. 여러 번 실행해도 됨.

alter table public.players add column if not exists comment text;

-- 이번 주 1위 아이디 (best_scores 와 같은 순서: 기록 높은 순, 같으면 먼저 세운 사람)
create or replace function public.weekly_top() returns text
language sql stable security definer set search_path = public as $$
  select name from best_scores order by t desc, created_at asc limit 1;
$$;

-- 한마디 저장: 지금 1위면 true, 아니면 false. 빈 글은 한마디 지우기. 비속어는 오류(23514)
create or replace function public.set_comment(p_token uuid, p_comment text) returns boolean
language plpgsql security definer set search_path = public as $$
declare pid text; c text := nullif(btrim(p_comment), '');
begin
  select id into pid from players where token = p_token;
  if not found then raise exception 'not logged in' using errcode = '28000'; end if;
  if pid is distinct from weekly_top() then return false; end if;
  if char_length(c) > 40 then raise exception 'too long' using errcode = '22001'; end if;
  if c is not null and is_bad_id(c) then raise exception 'bad words' using errcode = '23514'; end if;
  update players set comment = c where id = pid;
  return true;
end $$;

-- 지금 1위의 아이디와 한마디 (players 는 직접 못 읽으므로 함수로만)
create or replace function public.top_comment() returns table(name text, comment text)
language sql stable security definer set search_path = public as $$
  select id, comment from players where id = weekly_top() and comment is not null;
$$;

revoke all on function public.weekly_top(), public.set_comment(uuid, text), public.top_comment() from public;
grant execute on function public.set_comment(uuid, text), public.top_comment() to anon;
