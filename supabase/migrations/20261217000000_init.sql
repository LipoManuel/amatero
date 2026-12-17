-- Amatero: αρχικό σχήμα (v0.1)
-- Ρόλοι, Ενώσεις (ΕΠΣ), προφίλ χρηστών, βασικά αγωνιστικά δεδομένα και ο Super Admin.

create type public.app_role as enum ('super_admin', 'eps_admin', 'club_admin', 'referee');
create type public.account_status as enum ('pending', 'approved', 'rejected');
create type public.match_status as enum ('scheduled', 'finished', 'postponed', 'cancelled');

-- Email που γίνονται αυτόματα Super Admin όταν φτιαχτεί ο λογαριασμός τους.
create table public.super_admin_emails (
  email text primary key
);
insert into public.super_admin_emails (email) values ('lipomanuelbusiness@gmail.com');
alter table public.super_admin_emails enable row level security;
-- Κανένα policy: δεν διαβάζεται από το API, μόνο από τις functions παρακάτω.

-- Ενώσεις (ΕΠΣ)
create table public.unions (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique,
  region text,
  created_at timestamptz not null default now()
);

-- Προφίλ χρηστών
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text not null,
  full_name text,
  phone text,
  position text,
  role public.app_role not null,
  status public.account_status not null default 'pending',
  union_id uuid references public.unions (id) on delete set null,
  created_at timestamptz not null default now()
);

create or replace function public.is_super_admin()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'super_admin' and p.status = 'approved'
  );
$$;

create or replace function public.my_union_admin_of(target_union uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p
    where p.id = (select auth.uid()) and p.role = 'eps_admin'
      and p.status = 'approved' and p.union_id = target_union
  );
$$;

-- Νέος χρήστης -> προφίλ. Τα email της λίστας γίνονται Super Admin, οι υπόλοιποι μπαίνουν σε αναμονή έγκρισης.
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  requested text := coalesce(meta ->> 'account_type', 'club_admin');
  is_owner boolean;
begin
  select exists (select 1 from public.super_admin_emails s where lower(s.email) = lower(new.email)) into is_owner;
  if requested not in ('eps_admin', 'club_admin', 'referee') then
    requested := 'club_admin';
  end if;
  insert into public.profiles (id, email, full_name, phone, position, role, status, union_id)
  values (
    new.id,
    new.email,
    meta ->> 'full_name',
    meta ->> 'phone',
    meta ->> 'position',
    case when is_owner then 'super_admin'::public.app_role else requested::public.app_role end,
    case when is_owner then 'approved'::public.account_status else 'pending'::public.account_status end,
    nullif(meta ->> 'union_id', '')::uuid
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Αγωνιστικά δεδομένα
create table public.seasons (
  id uuid primary key default gen_random_uuid(),
  union_id uuid not null references public.unions (id) on delete cascade,
  name text not null,
  is_current boolean not null default false,
  unique (union_id, name)
);

create table public.competitions (
  id uuid primary key default gen_random_uuid(),
  season_id uuid not null references public.seasons (id) on delete cascade,
  name text not null,
  category text,
  sort_order int not null default 0
);

create table public.clubs (
  id uuid primary key default gen_random_uuid(),
  union_id uuid not null references public.unions (id) on delete cascade,
  name text not null,
  short_name text,
  home_ground text,
  unique (union_id, name)
);

create table public.matches (
  id uuid primary key default gen_random_uuid(),
  competition_id uuid not null references public.competitions (id) on delete cascade,
  matchday int not null,
  kickoff timestamptz,
  venue text,
  home_club_id uuid not null references public.clubs (id),
  away_club_id uuid not null references public.clubs (id),
  home_score int,
  away_score int,
  status public.match_status not null default 'scheduled',
  check (home_club_id <> away_club_id)
);
create index on public.matches (competition_id, matchday);
create index on public.seasons (union_id);
create index on public.competitions (season_id);
create index on public.clubs (union_id);
create index on public.profiles (union_id);
create index on public.matches (home_club_id);
create index on public.matches (away_club_id);

-- Βαθμολογία, υπολογισμένη από τους τελικούς αγώνες
create or replace view public.standings with (security_invoker = true) as
with rows as (
  select competition_id, home_club_id as club_id, home_score as gf, away_score as ga from public.matches where status = 'finished'
  union all
  select competition_id, away_club_id, away_score, home_score from public.matches where status = 'finished'
)
select r.competition_id, r.club_id, c.name as club_name,
  count(*)::int as played,
  count(*) filter (where gf > ga)::int as won,
  count(*) filter (where gf = ga)::int as drawn,
  count(*) filter (where gf < ga)::int as lost,
  sum(gf)::int as goals_for,
  sum(ga)::int as goals_against,
  (sum(gf) - sum(ga))::int as goal_diff,
  (count(*) filter (where gf > ga) * 3 + count(*) filter (where gf = ga))::int as points
from rows r join public.clubs c on c.id = r.club_id
group by r.competition_id, r.club_id, c.name;

-- Row Level Security
alter table public.unions enable row level security;
alter table public.profiles enable row level security;
alter table public.seasons enable row level security;
alter table public.competitions enable row level security;
alter table public.clubs enable row level security;
alter table public.matches enable row level security;

-- Δημόσια ανάγνωση
create policy "unions public read" on public.unions for select using (true);
create policy "seasons public read" on public.seasons for select using (true);
create policy "competitions public read" on public.competitions for select using (true);
create policy "clubs public read" on public.clubs for select using (true);
create policy "matches public read" on public.matches for select using (true);

-- Εγγραφή: Super Admin παντού, διαχειριστής ΕΠΣ μόνο στην Ένωσή του
create policy "unions super admin write" on public.unions for all
  using ((select public.is_super_admin())) with check ((select public.is_super_admin()));
create policy "seasons admin write" on public.seasons for all
  using ((select public.is_super_admin()) or public.my_union_admin_of(union_id))
  with check ((select public.is_super_admin()) or public.my_union_admin_of(union_id));
create policy "clubs admin write" on public.clubs for all
  using ((select public.is_super_admin()) or public.my_union_admin_of(union_id))
  with check ((select public.is_super_admin()) or public.my_union_admin_of(union_id));
create policy "competitions admin write" on public.competitions for all
  using ((select public.is_super_admin()) or public.my_union_admin_of((select s.union_id from public.seasons s where s.id = season_id)))
  with check ((select public.is_super_admin()) or public.my_union_admin_of((select s.union_id from public.seasons s where s.id = season_id)));
create policy "matches admin write" on public.matches for all
  using ((select public.is_super_admin()) or public.my_union_admin_of((select s.union_id from public.competitions c join public.seasons s on s.id = c.season_id where c.id = competition_id)))
  with check ((select public.is_super_admin()) or public.my_union_admin_of((select s.union_id from public.competitions c join public.seasons s on s.id = c.season_id where c.id = competition_id)));

-- Προφίλ: ο καθένας βλέπει το δικό του, ο Super Admin όλα, ο διαχειριστής ΕΠΣ όσα ανήκουν στην Ένωσή του
create policy "profiles read" on public.profiles for select
  using (id = (select auth.uid()) or (select public.is_super_admin()) or public.my_union_admin_of(union_id));
create policy "profiles super admin update" on public.profiles for update
  using ((select public.is_super_admin())) with check ((select public.is_super_admin()));

-- Ο απλός χρήστης δεν μπορεί να αλλάξει μόνος του ρόλο ή κατάσταση (δεν υπάρχει update policy για αυτόν).

revoke execute on function public.handle_new_user() from public, anon, authenticated;
