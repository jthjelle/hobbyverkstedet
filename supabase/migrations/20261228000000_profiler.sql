-- Hobbyverkstedet: en voksen logger inn, og hvert barn har sin egen profil.
-- Det eneste som identifiserer noen, er den voksnes e-post i auth.users.

create table public.children (
  id uuid primary key default gen_random_uuid(),
  parent uuid not null default auth.uid() references auth.users (id) on delete cascade,
  nick text not null check (char_length(btrim(nick)) between 1 and 20),
  figure text not null default 'katt' check (figure ~ '^[a-z0-9]{1,24}$'),
  created_at timestamptz not null default now()
);
create index children_parent on public.children (parent);

create table public.saves (
  child uuid primary key references public.children (id) on delete cascade,
  data jsonb not null check (jsonb_typeof(data) = 'object' and octet_length(data::text) <= 3000000),
  rev bigint not null default 1,
  updated_at timestamptz not null default now()
);

alter table public.children enable row level security;
alter table public.saves enable row level security;

-- Ingen tilgang uten innlogging, og ikke mer enn siden trenger med innlogging.
revoke all on public.children, public.saves from anon, authenticated;
grant select, delete on public.children to authenticated;
grant insert (nick, figure), update (nick, figure) on public.children to authenticated;
grant select on public.saves to authenticated;

create policy "egne barn: se" on public.children for select to authenticated using (parent = (select auth.uid()));
create policy "egne barn: lage" on public.children for insert to authenticated with check (parent = (select auth.uid()));
create policy "egne barn: endre" on public.children for update to authenticated using (parent = (select auth.uid())) with check (parent = (select auth.uid()));
create policy "egne barn: slette" on public.children for delete to authenticated using (parent = (select auth.uid()));
create policy "egne barns lagring: se" on public.saves for select to authenticated
  using (exists (select 1 from public.children c where c.id = child and c.parent = (select auth.uid())));

-- Høyst åtte barn per voksen
create function public.children_limit() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  perform pg_advisory_xact_lock(hashtextextended(new.parent::text, 0));
  if (select count(*) from public.children where parent = new.parent) >= 8 then
    raise exception 'too_many_children' using errcode = 'P0001';
  end if;
  return new;
end $$;
create trigger children_limit before insert on public.children for each row execute function public.children_limit();

-- Lagrer bare når enheten har sett den nyeste versjonen. Svaret er ny versjon, eller null når
-- en annen enhet kom først. Da henter siden den nyeste, slår sammen og prøver igjen.
create function public.put_save(p_child uuid, p_data jsonb, p_rev bigint) returns bigint
language plpgsql security definer set search_path = '' as $$
declare r bigint;
begin
  if not exists (select 1 from public.children where id = p_child and parent = (select auth.uid())) then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  if p_rev = 0 then
    insert into public.saves (child, data) values (p_child, p_data) on conflict (child) do nothing returning rev into r;
  else
    update public.saves set data = p_data, rev = rev + 1, updated_at = now() where child = p_child and rev = p_rev returning rev into r;
  end if;
  return r;
end $$;

-- Den voksne sletter kontoen selv. Barn og lagring slettes samtidig.
create function public.delete_account() returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not_allowed' using errcode = '42501'; end if;
  delete from auth.users where id = auth.uid();
end $$;

revoke all on function public.children_limit(), public.put_save(uuid, jsonb, bigint), public.delete_account() from public, anon, authenticated;
grant execute on function public.put_save(uuid, jsonb, bigint), public.delete_account() to authenticated;
