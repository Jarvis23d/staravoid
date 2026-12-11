-- 기록 조작 막기: 판을 시작할 때 서버가 시각을 적어 두고, 끝날 때 실제로 흐른 시간보다 긴 기록은 거절
-- 새 index.html 이 배포된 뒤에 SQL Editor 에서 통째로 실행. 여러 번 실행해도 됨.

alter table public.players add column if not exists run_start timestamptz;

create or replace function public.start_run(p_token uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  update players set run_start = now() where token = p_token;
  if not found then raise exception 'not logged in' using errcode = '28000'; end if;
end $$;

create or replace function public.submit_score(p_token uuid, p_t real) returns void
language plpgsql security definer set search_path = public as $$
declare pid text; started timestamptz;
begin
  -- 한 판에 기록 하나: 꺼내면서 바로 지움
  update players p set run_start = null from (select id, run_start from players where token = p_token for update) old
    where p.id = old.id returning old.id, old.run_start into pid, started;
  if pid is null then raise exception 'not logged in' using errcode = '28000'; end if;
  -- 시작 기록이 없거나, 버틴 시간이 실제로 흐른 시간(+통신 여유 3초)보다 길면 거절
  if started is null or p_t is null or p_t < 0 or p_t > extract(epoch from now() - started) + 3 then
    raise exception 'bad run' using errcode = '22023';
  end if;
  insert into scores(name, t, player) values (pid, p_t, pid);
end $$;

revoke all on function public.start_run(uuid) from public;
grant execute on function public.start_run(uuid), public.submit_score(uuid, real) to anon;
