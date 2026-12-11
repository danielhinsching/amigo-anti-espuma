-- Obs.: a API do Supabase recusa UPDATE sem WHERE, por isso todo update tem filtro.
-- Amigo Secreto Anti-Espuma — esquema do Supabase (já aplicado no projeto amigo-anti-espuma)
-- As tabelas ficam fechadas (RLS sem políticas). O site só conversa com o banco pelas funções abaixo:
--   meu_bilhete(token)        -> o participante vê o próprio nome e quem tirou
--   admin_*(senha, ...)       -> painel do admin, protegido pela senha (guardada com bcrypt)

create extension if not exists pgcrypto with schema extensions;

create table public.participantes (
  id uuid primary key default gen_random_uuid(),
  nome text not null,
  token text not null unique default encode(extensions.gen_random_bytes(9),'hex'),
  sorteado_id uuid references public.participantes(id) on delete set null,
  aberto_em timestamptz,
  criado_em timestamptz not null default now()
);
create table public.config (
  id int primary key default 1 check (id = 1),
  admin_hash text not null,
  sorteado_em timestamptz
);
alter table public.participantes enable row level security;
alter table public.config enable row level security;
revoke all on public.participantes, public.config from anon, authenticated;

create or replace function public._admin_ok(p_senha text) returns boolean
language sql security definer set search_path = public, extensions as $$
  select exists(select 1 from config where admin_hash = extensions.crypt(p_senha, admin_hash));
$$;
revoke all on function public._admin_ok(text) from public, anon, authenticated;

create or replace function public.meu_bilhete(p_token text, p_abrir boolean default false)
returns table(nome text, sorteado text, sorteio_feito boolean)
language plpgsql security definer set search_path = public as $$
declare me participantes;
begin
  select * into me from participantes where token = p_token;
  if not found then raise exception 'link_invalido'; end if;
  if p_abrir and me.sorteado_id is not null then
    update participantes set aberto_em = coalesce(aberto_em, now()) where id = me.id;
  end if;
  return query select me.nome,
    (select p.nome from participantes p where p.id = me.sorteado_id),
    me.sorteado_id is not null;
end $$;

create or replace function public.admin_listar(p_senha text)
returns table(id uuid, nome text, token text, aberto_em timestamptz, tem_par boolean, sorteado_em timestamptz)
language plpgsql security definer set search_path = public as $$
begin
  if not _admin_ok(p_senha) then raise exception 'senha_invalida'; end if;
  return query select p.id, p.nome, p.token, p.aberto_em, p.sorteado_id is not null,
    (select c.sorteado_em from config c) from participantes p order by p.nome;
end $$;

create or replace function public.admin_adicionar(p_senha text, p_nomes text[])
returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  if not _admin_ok(p_senha) then raise exception 'senha_invalida'; end if;
  insert into participantes(nome)
    select distinct on (lower(trim(x))) trim(x) from unnest(p_nomes) x
    where trim(x) <> '' and lower(trim(x)) not in (select lower(nome) from participantes)
    order by lower(trim(x));
  get diagnostics n = row_count;
  return n;
end $$;

-- remover alguém desfaz o sorteio (os pares precisam ser refeitos)
create or replace function public.admin_remover(p_senha text, p_id uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not _admin_ok(p_senha) then raise exception 'senha_invalida'; end if;
  update participantes set sorteado_id = null, aberto_em = null where sorteado_id is not null or aberto_em is not null;
  update config set sorteado_em = null where id = 1;
  delete from participantes where id = p_id;
end $$;

-- sorteio: embaralha e forma um ciclo único, então ninguém tira a si mesmo
create or replace function public.admin_sortear(p_senha text)
returns int language plpgsql security definer set search_path = public as $$
declare ids uuid[]; n int;
begin
  if not _admin_ok(p_senha) then raise exception 'senha_invalida'; end if;
  select array_agg(id order by random()) into ids from participantes;
  n := coalesce(array_length(ids,1),0);
  if n < 3 then raise exception 'minimo_3'; end if;
  for i in 1..n loop
    update participantes set sorteado_id = ids[(i % n) + 1], aberto_em = null where id = ids[i];
  end loop;
  update config set sorteado_em = now() where id = 1;
  return n;
end $$;

create or replace function public.admin_trocar_senha(p_senha text, p_nova text)
returns void language plpgsql security definer set search_path = public, extensions as $$
begin
  if not _admin_ok(p_senha) then raise exception 'senha_invalida'; end if;
  if length(p_nova) < 8 then raise exception 'senha_curta'; end if;
  update config set admin_hash = extensions.crypt(p_nova, extensions.gen_salt('bf')) where id = 1;
end $$;

revoke all on function public.meu_bilhete(text,boolean), public.admin_listar(text), public.admin_adicionar(text,text[]),
  public.admin_remover(text,uuid), public.admin_sortear(text), public.admin_trocar_senha(text,text) from public;
grant execute on function public.meu_bilhete(text,boolean), public.admin_listar(text), public.admin_adicionar(text,text[]),
  public.admin_remover(text,uuid), public.admin_sortear(text), public.admin_trocar_senha(text,text) to anon, authenticated;

-- senha inicial do painel (troque pelo próprio painel):
-- insert into public.config(id, admin_hash) values (1, extensions.crypt('SUA_SENHA', extensions.gen_salt('bf')));

-- fotos (douradas) de cada participante, mostradas no bilhete de quem tirou a pessoa
alter table public.participantes add column if not exists foto text;
-- admin_foto(senha, id, data_url) salva a foto; admin_listar e meu_bilhete passam a devolver a foto
-- (ver migration "fotos_participantes" no projeto Supabase)

-- admin_renomear(senha, id, nome): troca o nome (sem repetir nomes)
