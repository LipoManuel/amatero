-- =============================================================================
-- Club area bootstrap
--  1. Accounts the club creates (club-manage-member edge function) carry
--     club_id and level in app_metadata, which only the service role can set.
--     They get an approved player/coach profile and a club_members row.
--  2. An approved club president (club_admin with a club) is the club's
--     admin member; every club has a club_settings row.
--  3. Storage buckets for player photos and exercise images, per club.
-- =============================================================================

create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  app jsonb := coalesce(new.raw_app_meta_data, '{}'::jsonb);
  requested text := coalesce(meta ->> 'account_type', 'club_admin');
  is_owner boolean;
  invite public.union_members;
  target_union uuid;
  member_club public.clubs;
  member_level public.club_level;
begin
  -- 1. A member created by their club.
  if app ? 'club_id' then
    select * into member_club from public.clubs where id = nullif(app ->> 'club_id', '')::uuid;
    if member_club.id is null then
      raise exception 'Unknown club';
    end if;
    member_level := coalesce(nullif(app ->> 'club_level', ''), 'player')::public.club_level;
    insert into public.profiles (id, email, full_name, phone, position, role, status, union_id, club_id)
    values (new.id, new.email, coalesce(meta ->> 'full_name', ''), nullif(meta ->> 'phone', ''),
            nullif(meta ->> 'title', ''),
            case when member_level in ('admin', 'coach', 'staff') then 'coach' else 'player' end::public.app_role,
            'approved', member_club.union_id, member_club.id);
    insert into public.club_members (id, club_id, full_name, title, level, email, phone, must_change_password)
    values (new.id, member_club.id, coalesce(meta ->> 'full_name', ''), nullif(meta ->> 'title', ''),
            member_level, new.email, nullif(meta ->> 'phone', ''),
            coalesce((app ->> 'must_change_password')::boolean, true));
    return new;
  end if;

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
$function$;

-- 2. Every club has settings; an approved president is the club's admin.
create or replace function private.club_ensure_settings()
returns trigger language plpgsql security definer set search_path to '' as $$
begin
  insert into public.club_settings (club_id) values (new.id) on conflict (club_id) do nothing;
  return new;
end $$;

drop trigger if exists club_ensure_settings on public.clubs;
create trigger club_ensure_settings after insert on public.clubs
  for each row execute function private.club_ensure_settings();

create or replace function private.club_sync_president()
returns trigger language plpgsql security definer set search_path to '' as $$
begin
  if new.role = 'club_admin' and new.status = 'approved' and new.club_id is not null then
    insert into public.club_settings (club_id) values (new.club_id) on conflict (club_id) do nothing;
    insert into public.club_members (id, club_id, full_name, title, level, email, phone)
    values (new.id, new.club_id, coalesce(new.full_name, ''), coalesce(new.position, 'Πρόεδρος'), 'admin', new.email, new.phone)
    on conflict (id) do update set club_id = excluded.club_id, level = 'admin', active = true;
  end if;
  return new;
end $$;

drop trigger if exists club_sync_president on public.profiles;
create trigger club_sync_president after insert or update of role, status, club_id on public.profiles
  for each row execute function private.club_sync_president();

insert into public.club_settings (club_id) select id from public.clubs on conflict (club_id) do nothing;

insert into public.club_members (id, club_id, full_name, title, level, email, phone)
select p.id, p.club_id, coalesce(p.full_name, ''), coalesce(p.position, 'Πρόεδρος'), 'admin', p.email, p.phone
from public.profiles p
where p.role = 'club_admin' and p.status = 'approved' and p.club_id is not null
on conflict (id) do nothing;

-- 3. Storage. Photos: <member id>/<file>; exercise images: <club id>/<file>.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('club-player-photos', 'club-player-photos', false, 5242880, array['image/jpeg', 'image/png', 'image/webp']),
  ('club-exercise-media', 'club-exercise-media', false, 5242880, array['image/jpeg', 'image/png', 'image/webp', 'image/gif'])
on conflict (id) do nothing;

create or replace function private.club_photo_folder_in_my_club(folder text)
returns boolean language sql stable security definer set search_path to '' as $$
  select exists (
    select 1 from public.club_members m
    where m.id::text = folder and m.club_id = private.club_my_club()
  );
$$;
grant execute on function private.club_photo_folder_in_my_club(text) to authenticated;

create policy "club members read player photos" on storage.objects
  for select to authenticated
  using (bucket_id = 'club-player-photos'
         and private.club_photo_folder_in_my_club((storage.foldername(name))[1]));

create policy "club own or managers upload player photos" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'club-player-photos'
              and not private.club_is_spectator()
              and private.club_photo_folder_in_my_club((storage.foldername(name))[1])
              and ((storage.foldername(name))[1] = auth.uid()::text or private.club_is_staff_manager()));

create policy "club own or managers update player photos" on storage.objects
  for update to authenticated
  using (bucket_id = 'club-player-photos'
         and private.club_photo_folder_in_my_club((storage.foldername(name))[1])
         and ((storage.foldername(name))[1] = auth.uid()::text or private.club_is_staff_manager()));

create policy "club own or managers delete player photos" on storage.objects
  for delete to authenticated
  using (bucket_id = 'club-player-photos'
         and private.club_photo_folder_in_my_club((storage.foldername(name))[1])
         and ((storage.foldername(name))[1] = auth.uid()::text or private.club_is_staff_manager()));

create policy "club members read exercise media" on storage.objects
  for select to authenticated
  using (bucket_id = 'club-exercise-media'
         and (storage.foldername(name))[1] = private.club_my_club()::text);

create policy "club managers upload exercise media" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'club-exercise-media'
              and (storage.foldername(name))[1] = private.club_my_club()::text
              and private.club_is_staff_manager());

create policy "club managers update exercise media" on storage.objects
  for update to authenticated
  using (bucket_id = 'club-exercise-media'
         and (storage.foldername(name))[1] = private.club_my_club()::text
         and private.club_is_staff_manager());

create policy "club managers delete exercise media" on storage.objects
  for delete to authenticated
  using (bucket_id = 'club-exercise-media'
         and (storage.foldername(name))[1] = private.club_my_club()::text
         and private.club_is_staff_manager());
