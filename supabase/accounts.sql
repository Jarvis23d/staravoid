-- 별틈: 아이디/비밀번호 가입 + 아이디별 최고 기록 랭킹
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여넣고 Run. 한 번만 실행하면 됨.
-- 비밀번호는 bcrypt로 암호화해서 저장하고, 아무도(운영자 화면 포함) 원래 비밀번호를 볼 수 없음.

create extension if not exists pgcrypto with schema extensions;

create table public.players (
  id text primary key check (id ~ '^[a-z0-9_]{3,10}$'),  -- 영어 소문자·숫자·_ 3~10자
  pw text not null,                                      -- bcrypt 해시
  token uuid not null default gen_random_uuid(),         -- 로그인 유지용 열쇠
  created_at timestamptz not null default now()
);
alter table public.players enable row level security;    -- 규칙이 없으니 아무도 직접 못 읽음 (아래 함수로만 접근)

alter table public.scores add column player text references public.players(id);

-- 가입: 성공하면 로그인 열쇠(token)를 돌려줌. 아이디가 이미 있으면 오류(23505)
create function public.signup(p_id text, p_pw text) returns uuid
language plpgsql security definer set search_path = public, extensions as $$
declare tok uuid;
begin
  if length(p_pw) not between 4 and 72 then raise exception 'bad password' using errcode = '22023'; end if;
  insert into players(id, pw) values (lower(p_id), crypt(p_pw, gen_salt('bf'))) returning token into tok;
  return tok;
end $$;

-- 로그인: 맞으면 token, 틀리면 null
create function public.login(p_id text, p_pw text) returns uuid
language sql security definer set search_path = public, extensions as $$
  select token from players where id = lower(p_id) and pw = crypt(p_pw, pw);
$$;

-- 기록 저장: 로그인한 사람만, 이름은 그 사람 아이디로 고정
create function public.submit_score(p_token uuid, p_t real) returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into scores(name, t, player) select id, p_t, id from players where token = p_token;
  if not found then raise exception 'not logged in' using errcode = '28000'; end if;
end $$;

-- 랭킹: 아이디마다 최고 기록 하나 (같은 기록이면 먼저 세운 것). 예전 이름 기록은 안 보임
create view public.best_scores with (security_invoker = true) as
  select distinct on (player) player as name, t, created_at
  from scores where player is not null
  order by player, t desc, created_at asc;

-- 이제 기록은 submit_score로만 추가 (아무 이름으로 직접 넣는 것 막기)
drop policy "누구나 기록 추가" on public.scores;
revoke insert on public.scores from anon;

revoke all on function public.signup(text, text), public.login(text, text), public.submit_score(uuid, real) from public;
grant execute on function public.signup(text, text), public.login(text, text), public.submit_score(uuid, real) to anon;
grant select on public.best_scores to anon;
