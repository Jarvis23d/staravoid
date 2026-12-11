-- 기록 조작 막기: 판을 시작할 때 서버가 시각을 적어 두고, 끝날 때 실제로 흐른 시간보다 긴 기록은 거절하고 "!조작" 표시
-- 새 index.html 이 배포된 뒤에 SQL Editor 에서 통째로 실행. 여러 번 실행해도 됨.

alter table public.players add column if not exists run_start timestamptz;

create or replace function public.start_run(p_token uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  update players set run_start = now() where token = p_token;
  if not found then raise exception 'not logged in' using errcode = '28000'; end if;
end $$;

revoke all on function public.start_run(uuid) from public;
grant execute on function public.start_run(uuid) to anon;

-- ── 조작 표시 ──────────────────────────────────────────────
-- 가짜 시간을 보내다 걸린 아이디는 cheat = true, 랭킹에서 이름 옆에 "!조작"
-- 오류로 끝내면 표시까지 되돌려지므로, 오류 대신 false 를 돌려줌 (true = 저장됨)
alter table public.players add column if not exists cheat boolean not null default false;

drop function if exists public.submit_score(uuid, real);
create function public.submit_score(p_token uuid, p_t real) returns boolean
language plpgsql security definer set search_path = public as $$
declare pid text; started timestamptz;
begin
  select id, run_start into pid, started from players where token = p_token for update;
  if not found then raise exception 'not logged in' using errcode = '28000'; end if;
  update players set run_start = null where id = pid;
  if started is null or p_t is null then return false; end if; -- 시작 기록 없음(예전 화면·통신 실패): 거절만, 표시 안 함
  if p_t < 0 or p_t > extract(epoch from now() - started) + 10 then -- 통신 여유 10초를 넘는 기록은 조작
    update players set cheat = true where id = pid;
    return false;
  end if;
  insert into scores(name, t, player) values (pid, p_t, pid);
  return true;
end $$;

-- 조작 표시된 아이디 목록 (players 는 직접 못 읽으므로 함수로만)
create or replace function public.cheaters() returns setof text
language sql stable security definer set search_path = public as $$
  select id from players where cheat;
$$;

revoke all on function public.submit_score(uuid, real), public.cheaters() from public;
grant execute on function public.submit_score(uuid, real), public.cheaters() to anon;
