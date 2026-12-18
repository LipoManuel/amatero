-- Το σωματείο δημιουργείται όταν η Ένωση εγκρίνει την αίτηση του προέδρου του.

alter table public.clubs
  add column if not exists city text,
  add column if not exists founded_year int,
  add column if not exists colors text,
  add column if not exists email text,
  add column if not exists phone text,
  add column if not exists president_id uuid references public.profiles (id) on delete set null;
create index if not exists clubs_president_id_idx on public.clubs (president_id);

alter table public.profiles add column if not exists club_id uuid references public.clubs (id) on delete set null;
create index if not exists profiles_club_id_idx on public.profiles (club_id);

create table public.club_requests (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles (id) on delete cascade,
  union_id uuid not null references public.unions (id) on delete cascade,
  club_name text not null,
  founded_year int,
  city text,
  home_ground text,
  colors text,
  club_email text,
  club_phone text,
  status public.account_status not null default 'pending',
  club_id uuid references public.clubs (id) on delete set null,
  created_at timestamptz not null default now()
);
create index on public.club_requests (union_id);
create index on public.club_requests (club_id);
alter table public.club_requests enable row level security;
create policy "club requests read" on public.club_requests for select to authenticated
  using (profile_id = (select auth.uid()) or (select private.is_super_admin()) or private.my_union_admin_of(union_id));

create or replace function private.handle_new_user()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  requested text := coalesce(meta ->> 'account_type', 'club_admin');
  is_owner boolean;
  invite public.union_members;
  target_union uuid;
begin
  select exists (select 1 from public.super_admin_emails s where lower(s.email) = lower(new.email)) into is_owner;
  select * into invite from public.union_members m
    where m.can_manage and lower(m.email) = lower(new.email) and m.profile_id is null
    order by m.created_at limit 1;
  if requested not in ('eps_admin', 'club_admin', 'referee', 'scout', 'agent') then
    requested := 'club_admin';
  end if;
  target_union := case when requested in ('club_admin', 'referee') then nullif(meta ->> 'union_id', '')::uuid else null end;

  if is_owner then
    insert into public.profiles (id, email, full_name, phone, role, status)
    values (new.id, new.email, meta ->> 'full_name', meta ->> 'phone', 'super_admin', 'approved');
  elsif invite.id is not null then
    insert into public.profiles (id, email, full_name, phone, position, role, status, union_id)
    values (new.id, new.email, coalesce(nullif(meta ->> 'full_name', ''), invite.full_name), coalesce(nullif(meta ->> 'phone', ''), invite.phone),
            invite.title, 'eps_admin', 'approved', invite.union_id);
    update public.union_members set profile_id = new.id where id = invite.id;
  else
    insert into public.profiles (id, email, full_name, phone, position, organization, license_no, role, status, union_id)
    values (
      new.id, new.email, meta ->> 'full_name', meta ->> 'phone',
      case when requested in ('eps_admin', 'club_admin') then 'Πρόεδρος' else meta ->> 'position' end,
      nullif(meta ->> 'organization', ''), nullif(meta ->> 'license_no', ''),
      requested::public.app_role, 'pending', target_union
    );
    if requested = 'eps_admin' then
      insert into public.union_requests (profile_id, union_name, city, region, address, union_email, union_phone)
      values (new.id, coalesce(nullif(meta ->> 'union_name', ''), 'Νέα Ένωση'), meta ->> 'union_city', meta ->> 'union_region',
              meta ->> 'union_address', meta ->> 'union_email', meta ->> 'union_phone');
    elsif requested = 'club_admin' and target_union is not null then
      insert into public.club_requests (profile_id, union_id, club_name, founded_year, city, home_ground, colors, club_email, club_phone)
      values (new.id, target_union, coalesce(nullif(meta ->> 'club_name', ''), 'Νέο σωματείο'),
              case when (meta ->> 'club_founded') ~ '^\d{4}$' then (meta ->> 'club_founded')::int end,
              meta ->> 'club_city', meta ->> 'club_ground', meta ->> 'club_colors', meta ->> 'club_email', meta ->> 'club_phone');
    end if;
  end if;
  return new;
end;
$$;

create or replace function public.set_profile_status(target uuid, new_status public.account_status)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  t public.profiles;
  req public.union_requests;
  creq public.club_requests;
  new_union uuid;
  new_club uuid;
begin
  select * into t from public.profiles where id = target;
  if not found then
    raise exception 'Δεν βρέθηκε ο χρήστης';
  end if;
  if t.role = 'super_admin' then
    raise exception 'Ο Super Admin δεν αλλάζει από εδώ';
  end if;

  if not (private.is_super_admin()
          or (t.role in ('club_admin', 'referee') and t.union_id is not null and private.my_union_admin_of(t.union_id))) then
    raise exception 'Δεν έχεις δικαίωμα να εγκρίνεις αυτή την αίτηση';
  end if;

  select * into req from public.union_requests where profile_id = target;
  select * into creq from public.club_requests where profile_id = target;

  if t.role = 'eps_admin' and req.id is not null and req.union_id is null and new_status = 'approved' then
    if exists (select 1 from public.unions u where lower(u.name) = lower(req.union_name)) then
      raise exception 'Υπάρχει ήδη Ένωση με το όνομα %', req.union_name;
    end if;
    insert into public.unions (name, slug, region, city, address, email, phone, president_id)
    values (req.union_name, 'u-' || left(replace(gen_random_uuid()::text, '-', ''), 10), req.region, req.city,
            req.address, req.union_email, req.union_phone, target)
    returning id into new_union;
    update public.union_requests set status = 'approved', union_id = new_union where id = req.id;
    update public.profiles set status = 'approved', union_id = new_union where id = target;
    insert into public.union_members (union_id, full_name, title, email, phone, can_manage, profile_id)
    values (new_union, coalesce(t.full_name, t.email), 'Πρόεδρος', t.email, t.phone, true, target);
  elsif t.role = 'club_admin' and creq.id is not null and creq.club_id is null and new_status = 'approved' then
    if exists (select 1 from public.clubs c where c.union_id = creq.union_id and lower(c.name) = lower(creq.club_name)) then
      raise exception 'Υπάρχει ήδη σωματείο με το όνομα % σε αυτή την Ένωση', creq.club_name;
    end if;
    insert into public.clubs (union_id, name, city, founded_year, colors, home_ground, email, phone, president_id)
    values (creq.union_id, creq.club_name, creq.city, creq.founded_year, creq.colors, creq.home_ground,
            creq.club_email, creq.club_phone, target)
    returning id into new_club;
    update public.club_requests set status = 'approved', club_id = new_club where id = creq.id;
    update public.profiles set status = 'approved', club_id = new_club where id = target;
  else
    if req.id is not null and req.union_id is null then
      update public.union_requests set status = new_status where id = req.id;
    end if;
    if creq.id is not null and creq.club_id is null then
      update public.club_requests set status = new_status where id = creq.id;
    end if;
    update public.profiles set status = new_status where id = target;
  end if;
end;
$$;
revoke execute on function public.set_profile_status(uuid, public.account_status) from public, anon;
grant execute on function public.set_profile_status(uuid, public.account_status) to authenticated;
