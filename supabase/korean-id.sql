-- 아이디 규칙 변경: 한글·영어 소문자·숫자 2~10자 (_ 와 특수문자, 띄어쓰기 안 됨)
-- accounts.sql 을 실행한 뒤에 SQL Editor 에서 한 번 실행
alter table public.players drop constraint players_id_check;
alter table public.players add constraint players_id_check check (id ~ '^[a-z0-9가-힣]{2,10}$') not valid; -- not valid: 이미 가입한 아이디는 그대로 둠
