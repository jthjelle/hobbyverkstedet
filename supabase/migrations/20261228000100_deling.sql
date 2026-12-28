-- Delte oppskrifter. En oppskrift er privat til barnet ber om å dele den og en voksen godkjenner.
-- Den delte utgaven er en kopi: Endres oppskriften etterpå, må den nye utgaven godkjennes på nytt.

create table public.shared (
  id text primary key default 's' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 16),
  child uuid not null references public.children (id) on delete cascade,
  own_id text not null check (own_id ~ '^[a-z0-9]{1,24}$'),
  title text not null check (char_length(btrim(title)) between 1 and 24),
  w int not null check (w between 1 and 116),
  h int not null check (h between 1 and 116),
  g text not null check (g ~ '^[0-9a-z]+$'),
  photo boolean not null default false,
  nick text not null,
  figure text not null,
  status text not null default 'waiting' check (status in ('waiting', 'public', 'hidden', 'removed')),
  reviewed boolean not null default false,
  thumbs int not null default 0,
  hearts int not null default 0,
  stars int not null default 0,
  created_at timestamptz not null default now(),
  approved_at timestamptz,
  unique (child, own_id),
  check (length(g) = w * h * 2)
);
create index shared_new on public.shared (approved_at desc) where status = 'public';
create index shared_top on public.shared ((thumbs + hearts + stars) desc, approved_at desc) where status = 'public';

create table public.kudos (
  pattern text not null references public.shared (id) on delete cascade,
  child uuid not null references public.children (id) on delete cascade,
  kind text not null check (kind in ('thumbs', 'hearts', 'stars')),
  primary key (pattern, child)
);
create index kudos_child on public.kudos (child);

create table public.reports (
  id bigint generated always as identity primary key,
  pattern text not null references public.shared (id) on delete cascade,
  reporter uuid references auth.users (id) on delete set null,
  reason text not null check (reason in ('person', 'mean', 'other')),
  created_at timestamptz not null default now()
);
create index reports_pattern on public.reports (pattern);
create index reports_reporter on public.reports (reporter);
create index reports_time on public.reports (created_at);

create table public.admins (user_id uuid primary key references auth.users (id) on delete cascade);
create table public.blocked (user_id uuid primary key references auth.users (id) on delete cascade, created_at timestamptz not null default now());

-- Ingen leser eller skriver tabellene direkte. Alt går gjennom funksjonene under.
alter table public.shared enable row level security;
alter table public.kudos enable row level security;
alter table public.reports enable row level security;
alter table public.admins enable row level security;
alter table public.blocked enable row level security;
revoke all on public.shared, public.kudos, public.reports, public.admins, public.blocked from anon, authenticated;

create function public.owns_child(p_child uuid) returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.children where id = p_child and parent = (select auth.uid())) $$;

create function public.is_admin() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.admins where user_id = (select auth.uid())) $$;

-- Innlogget med e-post den siste halvtimen. Barnet kan altså ikke godkjenne på en enhet der den voksne er innlogget fra før.
create function public.is_fresh() returns boolean language sql stable security definer set search_path = '' as
$$ select coalesce((select max((e ->> 'timestamp')::bigint) from jsonb_array_elements(case when jsonb_typeof(auth.jwt() -> 'amr') = 'array' then auth.jwt() -> 'amr' else '[]'::jsonb end) e
     where jsonb_typeof(e) = 'object' and e ->> 'method' is distinct from 'token_refresh') > extract(epoch from now()) - 1800, false) $$;

-- Barnet ber om å dele
create function public.share_ask(p_child uuid, p_own text, p_title text, p_w int, p_h int, p_g text, p_photo boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare c public.children; s text;
begin
  if not public.owns_child(p_child) then raise exception 'not_allowed' using errcode = '42501'; end if;
  if exists (select 1 from public.blocked where user_id = auth.uid()) then raise exception 'blocked' using errcode = 'P0001'; end if;
  if p_title ~* '(https?:|www\.|@|\d[\d\s-]{5,}|\.(no|com|net|org|se|dk|pl|ua)\M)' then raise exception 'bad_title' using errcode = 'P0001'; end if;
  perform pg_advisory_xact_lock(hashtextextended(p_child::text, 1));
  select * into c from public.children where id = p_child;
  select status into s from public.shared where child = p_child and own_id = p_own;
  if s in ('removed', 'hidden') then raise exception 'removed' using errcode = 'P0001'; end if;
  if s is null and (select count(*) from public.shared where child = p_child) >= 60 then raise exception 'too_many' using errcode = 'P0001'; end if;
  insert into public.shared as x (child, own_id, title, w, h, g, photo, nick, figure)
    values (p_child, p_own, btrim(p_title), p_w, p_h, p_g, coalesce(p_photo, false), c.nick, c.figure)
  on conflict (child, own_id) do update set title = excluded.title, w = excluded.w, h = excluded.h, g = excluded.g, photo = excluded.photo,
    nick = excluded.nick, figure = excluded.figure, status = 'waiting', reviewed = false, approved_at = null;
end $$;

-- Det familien har delt eller venter på å dele
create function public.share_mine() returns table (id text, child uuid, own_id text, title text, w int, h int, g text, photo boolean, nick text, figure text, status text, thumbs int, hearts int, stars int)
language sql stable security definer set search_path = '' as $$
  select s.id, s.child, s.own_id, s.title, s.w, s.h, s.g, s.photo, s.nick, s.figure, s.status, s.thumbs, s.hearts, s.stars
  from public.shared s join public.children c on c.id = s.child where c.parent = (select auth.uid()) order by s.created_at $$;

create function public.share_approve(p_id text) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.shared s where s.id = p_id and s.status = 'waiting' and public.owns_child(s.child)) then raise exception 'not_allowed' using errcode = '42501'; end if;
  if exists (select 1 from public.blocked where user_id = auth.uid()) then raise exception 'blocked' using errcode = 'P0001'; end if;
  if not public.is_fresh() then raise exception 'not_fresh' using errcode = 'P0001'; end if;
  update public.shared set status = 'public', approved_at = now() where id = p_id;
end $$;

-- Gjør privat igjen. Det siden har fjernet, blir stående som fjernet.
create function public.share_off(p_id text) returns void language plpgsql security definer set search_path = '' as $$
begin
  delete from public.shared s where s.id = p_id and s.status in ('waiting', 'public') and public.owns_child(s.child);
end $$;

-- Det alle kan se. Ingen id-er til barn eller voksne er med.
create function public.shared_list(p_sort text default 'new', p_q text default '', p_from int default 0, p_id text default null, p_child uuid default null)
returns table (id text, title text, w int, h int, g text, nick text, figure text, thumbs int, hearts int, stars int, my text, mine boolean)
language sql stable security definer set search_path = '' as $$
  select s.id, s.title, s.w, s.h, s.g, s.nick, s.figure, s.thumbs, s.hearts, s.stars,
    (select k.kind from public.kudos k where k.pattern = s.id and k.child = p_child and public.owns_child(p_child)),
    coalesce(public.owns_child(s.child), false)
  from public.shared s
  where s.status = 'public' and (p_id is null or s.id = p_id)
    and (btrim(coalesce(p_q, '')) = '' or position(lower(btrim(p_q)) in lower(s.title)) > 0)
  order by case when p_sort = 'top' then s.thumbs + s.hearts + s.stars end desc nulls last, s.approved_at desc, s.id
  limit 24 offset least(greatest(coalesce(p_from, 0), 0), 5000) $$;

-- Én tommel, ett hjerte eller én stjerne per barn. Null tar den bort.
create function public.kudos_set(p_id text, p_child uuid, p_kind text) returns table (thumbs int, hearts int, stars int)
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_column
declare o uuid;
begin
  if not public.owns_child(p_child) then raise exception 'not_allowed' using errcode = '42501'; end if;
  select s.child into o from public.shared s where s.id = p_id and s.status = 'public' for update;
  if o is null or public.owns_child(o) then raise exception 'not_allowed' using errcode = '42501'; end if;
  if p_kind is null then delete from public.kudos k where k.pattern = p_id and k.child = p_child;
  else insert into public.kudos (pattern, child, kind) values (p_id, p_child, p_kind) on conflict (pattern, child) do update set kind = excluded.kind; end if;
  return query update public.shared s set
    thumbs = (select count(*) from public.kudos k where k.pattern = p_id and k.kind = 'thumbs'),
    hearts = (select count(*) from public.kudos k where k.pattern = p_id and k.kind = 'hearts'),
    stars = (select count(*) from public.kudos k where k.pattern = p_id and k.kind = 'stars')
    where s.id = p_id returning s.thumbs, s.hearts, s.stars;
end $$;

-- Alle kan si fra, også uten innlogging. Første melding skjuler oppskriften til den er vurdert.
-- Er den vurdert og funnet i orden, blir den stående, men meldingen kommer i køen.
create function public.share_report(p_id text, p_reason text) returns void language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.shared s where s.id = p_id and s.status = 'public') then return; end if;
  if auth.uid() is null and (select count(*) from public.reports where reporter is null and created_at > now() - interval '1 hour') >= 30 then raise exception 'too_many' using errcode = 'P0001'; end if;
  if auth.uid() is not null and (select count(*) from public.reports where reporter = auth.uid() and created_at > now() - interval '1 hour') >= 10 then raise exception 'too_many' using errcode = 'P0001'; end if;
  insert into public.reports (pattern, reporter, reason) values (p_id, auth.uid(), p_reason);
  update public.shared set status = 'hidden' where id = p_id and not reviewed;
end $$;

-- For den som driver siden
create function public.admin_queue() returns table (id text, title text, w int, h int, g text, photo boolean, nick text, figure text, status text, reasons text[], approved_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'not_allowed' using errcode = '42501'; end if;
  return query select s.id, s.title, s.w, s.h, s.g, s.photo, s.nick, s.figure, s.status, array(select distinct r.reason from public.reports r where r.pattern = s.id), s.approved_at
    from public.shared s where s.status = 'hidden' or (s.status = 'public' and (not s.reviewed or exists (select 1 from public.reports r where r.pattern = s.id)))
    order by (s.status = 'hidden') desc, exists (select 1 from public.reports r where r.pattern = s.id) desc, s.approved_at desc limit 100;
end $$;

create function public.admin_set(p_id text, p_ok boolean, p_block boolean default false) returns void language plpgsql security definer set search_path = '' as $$
declare u uuid;
begin
  if not public.is_admin() then raise exception 'not_allowed' using errcode = '42501'; end if;
  if p_ok then
    update public.shared set status = 'public', reviewed = true where id = p_id and status in ('public', 'hidden');
    delete from public.reports where pattern = p_id;
  else
    select c.parent into u from public.shared s join public.children c on c.id = s.child where s.id = p_id;
    update public.shared set status = 'removed', reviewed = true where id = p_id;
    if p_block and u is not null then
      insert into public.blocked (user_id) values (u) on conflict do nothing;
      update public.shared s set status = 'removed' from public.children c where c.id = s.child and c.parent = u;
    end if;
  end if;
end $$;

revoke all on function public.owns_child(uuid), public.is_admin(), public.is_fresh(), public.share_ask(uuid, text, text, int, int, text, boolean), public.share_mine(), public.share_approve(text), public.share_off(text),
  public.shared_list(text, text, int, text, uuid), public.kudos_set(text, uuid, text), public.share_report(text, text), public.admin_queue(), public.admin_set(text, boolean, boolean) from public, anon, authenticated;
grant execute on function public.shared_list(text, text, int, text, uuid), public.share_report(text, text) to anon, authenticated;
grant execute on function public.is_admin(), public.is_fresh(), public.share_ask(uuid, text, text, int, int, text, boolean), public.share_mine(), public.share_approve(text), public.share_off(text),
  public.kudos_set(text, uuid, text), public.admin_queue(), public.admin_set(text, boolean, boolean) to authenticated;
