-- Boulder Report: esquema da base de dados (Supabase / Postgres)
-- Cola tudo no Supabase: SQL Editor > New query > Run.

-- Perfis (um por conta)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null check (username ~ '^[a-z0-9._]{3,24}$'),
  nome text not null check (char_length(nome) between 1 and 40),
  nivel text not null default 'Intermédio' check (nivel in ('Iniciante','Intermédio','Avançado')),
  desde int check (desde is null or desde between 1950 and 2100),
  gyms text[] not null default '{}',
  created_at timestamptz not null default now()
);

-- Telemóvel: privado, só o próprio vê. Outros só o encontram pelo número exato.
create table if not exists public.contacts (
  id uuid primary key references public.profiles(id) on delete cascade,
  tel text check (tel is null or tel ~ '^[0-9+ ]{6,20}$')
);

-- Reviews de ginásios
create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  gym text not null check (char_length(gym) <= 60),
  user_id uuid not null references public.profiles(id) on delete cascade default auth.uid(),
  stars int not null check (stars between 1 and 5),
  txt text not null default '' check (char_length(txt) <= 400),
  styles text[] not null default '{}',
  created_at timestamptz not null default now()
);

-- Updates (afluência e setting novo)
create table if not exists public.updates (
  id uuid primary key default gen_random_uuid(),
  gym text not null check (char_length(gym) <= 60),
  user_id uuid not null references public.profiles(id) on delete cascade default auth.uid(),
  kind text not null default 'crowd' check (kind in ('crowd','setting','info')),
  crowd int check (crowd is null or crowd between 0 and 100),
  txt text not null default '' check (char_length(txt) <= 140),
  created_at timestamptz not null default now()
);

-- Sessões de treino de grupo
create table if not exists public.sessions (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null references public.profiles(id) on delete cascade default auth.uid(),
  gym text not null check (char_length(gym) <= 60),
  quando text not null check (char_length(quando) between 1 and 60),
  lvl text not null default 'mid' check (lvl in ('ini','mid','adv')),
  txt text not null default '' check (char_length(txt) <= 300),
  pub boolean not null default true,
  created_at timestamptz not null default now()
);

-- Quem vai / quem foi convidado
create table if not exists public.session_members (
  session_id uuid not null references public.sessions(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  status text not null check (status in ('invited','going','declined')),
  invited_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (session_id, user_id)
);

-- Mensagens privadas
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  from_id uuid not null references public.profiles(id) on delete cascade default auth.uid(),
  to_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 1000),
  session_id uuid references public.sessions(id) on delete set null,
  read_at timestamptz,
  created_at timestamptz not null default now(),
  check (from_id <> to_id)
);
create index if not exists messages_to_idx on public.messages(to_id, created_at desc);
create index if not exists messages_from_idx on public.messages(from_id, created_at desc);

-- Amizades
create table if not exists public.friendships (
  requester uuid not null references public.profiles(id) on delete cascade default auth.uid(),
  addressee uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','accepted')),
  created_at timestamptz not null default now(),
  primary key (requester, addressee),
  check (requester <> addressee)
);

-- Funções auxiliares (security definer evita recursão nas regras)
-- Ficam num esquema privado, fora da API pública
create schema if not exists app;
create or replace function app.is_member(s uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from session_members m where m.session_id = s and m.user_id = auth.uid());
$$;
create or replace function app.session_visible(s uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from sessions x where x.id = s and (x.pub or x.owner = auth.uid()))
      or exists(select 1 from session_members m where m.session_id = s and m.user_id = auth.uid());
$$;
create or replace function app.session_owner(s uuid) returns uuid
language sql stable security definer set search_path = public as $$
  select owner from sessions where id = s;
$$;
create or replace function app.session_public(s uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce((select pub from sessions where id = s), false);
$$;

-- Regras de acesso (RLS)
alter table public.profiles enable row level security;
alter table public.contacts enable row level security;
alter table public.reviews enable row level security;
alter table public.updates enable row level security;
alter table public.sessions enable row level security;
alter table public.session_members enable row level security;
alter table public.messages enable row level security;
alter table public.friendships enable row level security;

drop policy if exists "perfis visiveis" on public.profiles;
create policy "perfis visiveis" on public.profiles for select using (true);
drop policy if exists "criar o meu perfil" on public.profiles;
create policy "criar o meu perfil" on public.profiles for insert to authenticated with check (id = auth.uid());
drop policy if exists "editar o meu perfil" on public.profiles;
create policy "editar o meu perfil" on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists "o meu contacto" on public.contacts;
create policy "o meu contacto" on public.contacts for all to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists "reviews publicas" on public.reviews;
create policy "reviews publicas" on public.reviews for select using (true);
drop policy if exists "escrever review" on public.reviews;
create policy "escrever review" on public.reviews for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "apagar review" on public.reviews;
create policy "apagar review" on public.reviews for delete to authenticated using (user_id = auth.uid());

drop policy if exists "updates publicos" on public.updates;
create policy "updates publicos" on public.updates for select using (true);
drop policy if exists "escrever update" on public.updates;
create policy "escrever update" on public.updates for insert to authenticated with check (user_id = auth.uid());
drop policy if exists "apagar update" on public.updates;
create policy "apagar update" on public.updates for delete to authenticated using (user_id = auth.uid());

drop policy if exists "ver sessoes" on public.sessions;
create policy "ver sessoes" on public.sessions for select to authenticated using (pub or owner = auth.uid() or app.is_member(id));
drop policy if exists "criar sessao" on public.sessions;
create policy "criar sessao" on public.sessions for insert to authenticated with check (owner = auth.uid());
drop policy if exists "editar sessao" on public.sessions;
create policy "editar sessao" on public.sessions for update to authenticated using (owner = auth.uid()) with check (owner = auth.uid());
drop policy if exists "apagar sessao" on public.sessions;
create policy "apagar sessao" on public.sessions for delete to authenticated using (owner = auth.uid());

drop policy if exists "ver membros" on public.session_members;
create policy "ver membros" on public.session_members for select to authenticated using (user_id = auth.uid() or app.session_visible(session_id));
drop policy if exists "convidar ou juntar" on public.session_members;
create policy "convidar ou juntar" on public.session_members for insert to authenticated with check (
  (app.session_owner(session_id) = auth.uid() and status = 'invited' and invited_by = auth.uid())
  or (user_id = auth.uid() and status = 'going' and (app.session_public(session_id) or app.session_owner(session_id) = auth.uid()))
);
drop policy if exists "responder" on public.session_members;
create policy "responder" on public.session_members for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid() and status in ('going','declined'));
drop policy if exists "sair ou remover" on public.session_members;
create policy "sair ou remover" on public.session_members for delete to authenticated using (user_id = auth.uid() or app.session_owner(session_id) = auth.uid());

drop policy if exists "as minhas mensagens" on public.messages;
create policy "as minhas mensagens" on public.messages for select to authenticated using (from_id = auth.uid() or to_id = auth.uid());
drop policy if exists "enviar mensagem" on public.messages;
create policy "enviar mensagem" on public.messages for insert to authenticated with check (from_id = auth.uid());
drop policy if exists "marcar como lida" on public.messages;
create policy "marcar como lida" on public.messages for update to authenticated using (to_id = auth.uid()) with check (to_id = auth.uid());

drop policy if exists "as minhas amizades" on public.friendships;
create policy "as minhas amizades" on public.friendships for select to authenticated using (requester = auth.uid() or addressee = auth.uid());
drop policy if exists "pedir amizade" on public.friendships;
create policy "pedir amizade" on public.friendships for insert to authenticated with check (requester = auth.uid() and status = 'pending');
drop policy if exists "aceitar amizade" on public.friendships;
create policy "aceitar amizade" on public.friendships for update to authenticated using (addressee = auth.uid()) with check (addressee = auth.uid() and status = 'accepted');
drop policy if exists "remover amizade" on public.friendships;
create policy "remover amizade" on public.friendships for delete to authenticated using (requester = auth.uid() or addressee = auth.uid());

-- Procurar alguém pelo número exato (devolve só o id, nunca o número)
create or replace function public.find_by_phone(q text) returns uuid
language sql stable security definer set search_path = public as $$
  select c.id from contacts c
  where length(regexp_replace(q, '\D', '', 'g')) >= 9
    and right(regexp_replace(c.tel, '\D', '', 'g'), 9) = right(regexp_replace(q, '\D', '', 'g'), 9)
    and auth.uid() is not null
  limit 1;
$$;
revoke all on function public.find_by_phone(text) from public, anon;
grant execute on function public.find_by_phone(text) to authenticated;

revoke all on schema app from public, anon;
grant usage on schema app to authenticated;
revoke all on all functions in schema app from public, anon;
grant execute on all functions in schema app to authenticated;

-- Acesso pela API (projetos novos do Supabase já não dão este acesso sozinhos)
grant usage on schema public to anon, authenticated;
grant select on public.profiles, public.reviews, public.updates to anon;
grant select, insert, update, delete on
  public.profiles, public.contacts, public.reviews, public.updates,
  public.sessions, public.session_members, public.messages, public.friendships
  to authenticated;

-- Só se pode mudar o que faz sentido
revoke update on public.messages from authenticated, anon;
grant update (read_at) on public.messages to authenticated;
revoke update on public.session_members from authenticated, anon;
grant update (status) on public.session_members to authenticated;
revoke update on public.friendships from authenticated, anon;
grant update (status) on public.friendships to authenticated;

-- Mensagens e convites em tempo real
do $$ begin
  begin alter publication supabase_realtime add table public.messages; exception when others then null; end;
  begin alter publication supabase_realtime add table public.session_members; exception when others then null; end;
  begin alter publication supabase_realtime add table public.friendships; exception when others then null; end;
end $$;
