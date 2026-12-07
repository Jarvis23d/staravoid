-- 비속어·욕설이 들어간 아이디로는 가입 못 하게
-- 숫자를 끼워 넣어 피하는 것(시1발 등)도 막으려고 숫자를 뺀 뒤 검사
-- 단어를 더하거나 빼려면 아래 배열을 고치고 다시 실행. 게임 쪽(index.html 의 BAD_WORDS)도 같이 고치면 입력할 때 바로 안내됨
-- 이미 가입한 아이디는 그대로 둠 (not valid)

create or replace function public.is_bad_id(p_id text) returns boolean
language sql immutable as $$
  select exists (
    select 1 from unnest(array[
      '시발','씨발','씨바','시바','씨빨','시빨','쉬발','슈발','씹',
      '병신','븅신','빙신','좆','존나','졸라','좃','개새','새끼','쌔끼','색기',
      '미친','미쳤','지랄','염병','엠창','느금','니미','니애미','애미','애비','에미',
      '섹스','보지','자지','걸레','창녀','후장','딸딸이','닥쳐',
      'fuck','fuk','shit','bitch','sex','dick','pussy','asshole','cunt','nigger','nigga','porn',
      'ssibal','sibal','tlqkf','qudtls','tlbal','byungsin'
    ]) as w
    where regexp_replace(lower(p_id), '[0-9]', '', 'g') like '%' || w || '%'
  );
$$;

alter table public.players drop constraint if exists players_id_clean;
alter table public.players add constraint players_id_clean check (not public.is_bad_id(id)) not valid; -- 어기면 오류 23514
