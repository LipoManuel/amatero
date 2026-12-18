-- =============================================================================
-- Σωματεία: κανόνες πρόσβασης, triggers, συναρτήσεις και views
-- (ίδιοι κανόνες με τον Αστέρα Ιτέας + περιορισμός στο σωματείο του μέλους).
-- =============================================================================

-- ---------------------------------------------------------------------------
-- RLS σε όλους τους πίνακες + κάθε μέλος μόνο στο σωματείο του + θεατής μόνο ανάγνωση
-- ---------------------------------------------------------------------------
create or replace function private.club_block_spectator_writes()
returns trigger language plpgsql set search_path = '' as $$
begin
  if private.club_is_spectator() then
    raise exception 'Λειτουργία θεατή: δεν επιτρέπονται αλλαγές.'
      using errcode = '42501', hint = 'spectator_read_only';
  end if;
  return null;
end;
$$;

do $$
declare t text;
begin
  foreach t in array array[
    'club_members', 'club_settings', 'club_match_info', 'club_squad_calls', 'club_cards',
    'club_match_events', 'club_match_attendance', 'club_training_templates', 'club_training_sessions',
    'club_training_slot_skips', 'club_attendance', 'club_attendance_reasons', 'club_exercises',
    'club_session_exercises', 'club_rules_versions', 'club_rule_sections', 'club_rule_acceptances',
    'club_announcements', 'club_equipment_items', 'club_equipment_issues'
  ] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format(
      'create policy "own club only" on public.%I as restrictive for all to authenticated '
      'using (club_id = (select private.club_my_club())) with check (club_id = (select private.club_my_club()))', t);
    execute format(
      'create policy "spectator reads" on public.%I for select to authenticated using ((select private.club_is_spectator()))', t);
    execute format(
      'create policy "spectator cannot insert" on public.%I as restrictive for insert to authenticated '
      'with check (not (select private.club_is_spectator()))', t);
    execute format(
      'create policy "spectator cannot update" on public.%I as restrictive for update to authenticated '
      'using (not (select private.club_is_spectator())) with check (not (select private.club_is_spectator()))', t);
    execute format(
      'create policy "spectator cannot delete" on public.%I as restrictive for delete to authenticated '
      'using (not (select private.club_is_spectator()))', t);
    execute format(
      'create trigger zz_block_spectator_writes before insert or update or delete on public.%I '
      'for each statement execute function private.club_block_spectator_writes()', t);
  end loop;
end $$;

-- Διάβασμα από κάθε ενεργό μέλος, όπου δεν υπάρχει πιο αυστηρός κανόνας.
do $$
declare t text;
begin
  foreach t in array array[
    'club_members', 'club_settings', 'club_match_info', 'club_cards', 'club_match_events',
    'club_training_templates', 'club_training_sessions', 'club_exercises', 'club_rules_versions',
    'club_rule_sections', 'club_rule_acceptances', 'club_announcements', 'club_equipment_items'
  ] loop
    execute format(
      'create policy "members can read" on public.%I for select to authenticated using ((select private.club_is_member()))', t);
  end loop;
end $$;

-- Ο διαχειριστής (πρόεδρος) διαχειρίζεται.
do $$
declare t text;
begin
  foreach t in array array[
    'club_settings', 'club_rules_versions', 'club_rule_sections', 'club_equipment_items', 'club_equipment_issues'
  ] loop
    execute format(
      'create policy "admin manages" on public.%I for all to authenticated '
      'using ((select private.club_is_admin())) with check ((select private.club_is_admin()))', t);
  end loop;
end $$;

-- Προπονητής ή διαχειριστής.
do $$
declare t text;
begin
  foreach t in array array[
    'club_match_info', 'club_squad_calls', 'club_cards', 'club_match_events', 'club_match_attendance',
    'club_training_templates', 'club_training_sessions', 'club_training_slot_skips', 'club_attendance',
    'club_attendance_reasons', 'club_exercises', 'club_session_exercises'
  ] loop
    execute format(
      'create policy "managers manage" on public.%I for all to authenticated '
      'using ((select private.club_is_staff_manager())) with check ((select private.club_is_staff_manager()))', t);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- club_members
-- ---------------------------------------------------------------------------
create policy "members update own profile" on public.club_members
  for update to authenticated
  using (id = (select auth.uid()) and (select private.club_is_member()))
  with check (id = (select auth.uid()));
create policy "managers update profiles" on public.club_members
  for update to authenticated
  using ((select private.club_is_staff_manager())) with check ((select private.club_is_staff_manager()));
create policy "admin inserts profiles" on public.club_members
  for insert to authenticated with check ((select private.club_is_admin()));
create policy "admin deletes profiles" on public.club_members
  for delete to authenticated using ((select private.club_is_admin()));
create policy "spectators hidden from members" on public.club_members
  as restrictive for select to authenticated
  using (level::text <> 'spectator' or id = (select auth.uid())
         or (select private.club_is_admin()) or (select private.club_is_spectator()));

create or replace function private.club_guard_member_update()
returns trigger language plpgsql set search_path = '' as $$
declare
  me  uuid := auth.uid();
  lvl public.club_level := private.club_current_level();
  own boolean := old.id is not distinct from me;
begin
  if not private.club_is_client_request() or lvl = 'admin' then
    return new;
  end if;
  if new.id is distinct from old.id or new.created_at is distinct from old.created_at
     or new.club_id is distinct from old.club_id then
    raise exception 'Profile id and creation date cannot change' using errcode = '42501';
  end if;
  if new.level is distinct from old.level or new.title is distinct from old.title then
    raise exception 'Only an admin can change a member''s level or title' using errcode = '42501';
  end if;
  if new.must_change_password is distinct from old.must_change_password
     and not (own and new.must_change_password = false) then
    raise exception 'Only an admin can require a password change' using errcode = '42501';
  end if;
  if lvl = 'coach' and old.level = 'player' and not own then
    if new.email is distinct from old.email then
      raise exception 'A coach cannot change a member''s email' using errcode = '42501';
    end if;
    return new;
  end if;
  if new.shirt_number          is distinct from old.shirt_number
  or new.position              is distinct from old.position
  or new.active                is distinct from old.active
  or new.joined_on             is distinct from old.joined_on
  or new.favourite_positions   is distinct from old.favourite_positions
  or new.alternative_positions is distinct from old.alternative_positions then
    raise exception 'Only an admin (or a coach, for players) can change shirt number, positions, date joined or active status'
      using errcode = '42501';
  end if;
  if new.is_injured is distinct from old.is_injured and lvl is distinct from 'coach' then
    raise exception 'Only a coach or admin can mark a player injured' using errcode = '42501';
  end if;
  if not own
     and (new.full_name      is distinct from old.full_name
       or new.phone          is distinct from old.phone
       or new.email          is distinct from old.email
       or new.height_cm      is distinct from old.height_cm
       or new.weight_kg      is distinct from old.weight_kg
       or new.preferred_foot is distinct from old.preferred_foot
       or new.photo_path     is distinct from old.photo_path) then
    raise exception 'You can only change your own details' using errcode = '42501';
  end if;
  return new;
end;
$$;
create trigger club_members_guard_update
  before update on public.club_members
  for each row execute function private.club_guard_member_update();

-- ---------------------------------------------------------------------------
-- Αποστολή: οι παίκτες τη βλέπουν μόνο όταν δημοσιευτεί
-- ---------------------------------------------------------------------------
create policy "read published squads" on public.club_squad_calls
  for select to authenticated
  using (
    (select private.club_is_member())
    and exists (
      select 1 from public.club_match_info i
      where i.match_id = club_squad_calls.match_id and i.club_id = club_squad_calls.club_id and i.squad_published
    )
  );

-- ---------------------------------------------------------------------------
-- Παρουσίες προπονήσεων
-- ---------------------------------------------------------------------------
create policy "read own attendance, or all for captain and managers" on public.club_attendance
  for select to authenticated
  using ((select private.club_is_member())
         and (profile_id = (select auth.uid()) or (select private.club_can_view_all_attendance())));
create policy "players insert own rsvp" on public.club_attendance
  for insert to authenticated
  with check (profile_id = (select auth.uid()) and (select private.club_current_level()) in ('player', 'captain'));
create policy "players update own rsvp" on public.club_attendance
  for update to authenticated
  using (profile_id = (select auth.uid()) and (select private.club_current_level()) in ('player', 'captain'))
  with check (profile_id = (select auth.uid()));

create or replace function private.club_guard_attendance_write()
returns trigger language plpgsql set search_path = '' as $$
begin
  if private.club_is_client_request() and not private.club_is_staff_manager() then
    if tg_op = 'INSERT' then
      if new.present is not null then
        raise exception 'Only a coach or admin can set presence' using errcode = '42501';
      end if;
    elsif new.present    is distinct from old.present
       or new.session_id is distinct from old.session_id
       or new.profile_id is distinct from old.profile_id then
      raise exception 'Players can only change their RSVP' using errcode = '42501';
    end if;
  end if;
  return new;
end;
$$;
create trigger club_attendance_guard_write
  before insert or update on public.club_attendance
  for each row execute function private.club_guard_attendance_write();

create or replace function private.club_track_response_time()
returns trigger language plpgsql set search_path = '' as $$
begin
  if tg_op = 'INSERT' then
    if new.response is not null then new.responded_at := now(); end if;
  elsif new.response is distinct from old.response then
    new.responded_at := case when new.response is null then null else now() end;
  end if;
  return new;
end;
$$;
create trigger club_attendance_track_response_time
  before insert or update on public.club_attendance
  for each row execute function private.club_track_response_time();
create trigger club_attendance_set_updated_at
  before update on public.club_attendance
  for each row execute function private.club_set_updated_at();

create policy "read own reason, or all for coach/admin" on public.club_attendance_reasons
  for select to authenticated
  using ((select private.club_is_member()) and (profile_id = (select auth.uid()) or (select private.club_is_staff_manager())));
create policy "write own reason" on public.club_attendance_reasons
  for all to authenticated
  using (profile_id = (select auth.uid()) and (select private.club_is_member()))
  with check (profile_id = (select auth.uid()) and (select private.club_is_member()));
create trigger club_attendance_reasons_set_updated_at
  before update on public.club_attendance_reasons
  for each row execute function private.club_set_updated_at();

create or replace function private.club_guard_rsvp_lock()
returns trigger language plpgsql set search_path = '' as $$
declare
  starts timestamptz;
  lock_hours int;
  changes_answer boolean;
begin
  if not private.club_is_client_request() or private.club_is_staff_manager() then
    return new;
  end if;
  if tg_table_name = 'club_attendance' then
    changes_answer := case
      when tg_op = 'INSERT' then new.response is not null
      else new.response is distinct from old.response or new.late_eta is distinct from old.late_eta
    end;
  else
    changes_answer := true;
  end if;
  if not changes_answer then
    return new;
  end if;
  select s.starts_at into starts from public.club_training_sessions s where s.id = new.session_id;
  select st.rsvp_lock_hours into lock_hours from public.club_settings st where st.club_id = new.club_id;
  if starts is not null and now() > starts - make_interval(hours => coalesce(lock_hours, 2)) then
    raise exception 'RSVP locked: answers close % hours before the session', coalesce(lock_hours, 2)
      using errcode = 'P0001', hint = 'rsvp_locked';
  end if;
  return new;
end;
$$;
create trigger club_attendance_rsvp_lock
  before insert or update on public.club_attendance
  for each row execute function private.club_guard_rsvp_lock();
create trigger club_attendance_reasons_rsvp_lock
  before insert or update on public.club_attendance_reasons
  for each row execute function private.club_guard_rsvp_lock();

-- ---------------------------------------------------------------------------
-- Συμμετοχή στους αγώνες
-- ---------------------------------------------------------------------------
create policy "read own match answer, or all for captain and managers" on public.club_match_attendance
  for select to authenticated
  using ((select private.club_is_member())
         and (profile_id = (select auth.uid()) or (select private.club_can_view_all_attendance())));
create policy "players insert own match answer" on public.club_match_attendance
  for insert to authenticated
  with check (profile_id = (select auth.uid()) and (select private.club_current_level()) in ('player', 'captain'));
create policy "players update own match answer" on public.club_match_attendance
  for update to authenticated
  using (profile_id = (select auth.uid()) and (select private.club_current_level()) in ('player', 'captain'))
  with check (profile_id = (select auth.uid()));
create trigger club_match_attendance_set_updated_at
  before update on public.club_match_attendance
  for each row execute function private.club_set_updated_at();
create trigger club_match_attendance_track_response_time
  before insert or update on public.club_match_attendance
  for each row execute function private.club_track_response_time();

create or replace function private.club_guard_match_rsvp()
returns trigger language plpgsql set search_path = '' as $$
declare
  kick timestamptz;
  lock_hours int;
begin
  if not private.club_is_client_request() or private.club_is_staff_manager() then
    return new;
  end if;
  if tg_op = 'UPDATE' and (new.match_id is distinct from old.match_id or new.profile_id is distinct from old.profile_id) then
    raise exception 'Players can only change their answer' using errcode = '42501';
  end if;
  if tg_op = 'UPDATE' and new.response is not distinct from old.response then
    return new;
  end if;
  select m.kickoff into kick from public.matches m where m.id = new.match_id;
  select st.match_rsvp_lock_hours into lock_hours from public.club_settings st where st.club_id = new.club_id;
  lock_hours := coalesce(lock_hours, 3);
  if kick is not null and now() > kick - make_interval(hours => lock_hours) then
    raise exception 'Match RSVP locked: answers close % hours before kickoff', lock_hours
      using errcode = 'P0001', hint = 'match_rsvp_locked';
  end if;
  return new;
end;
$$;
create trigger club_match_attendance_rsvp_lock
  before insert or update on public.club_match_attendance
  for each row execute function private.club_guard_match_rsvp();

-- ---------------------------------------------------------------------------
-- Πλάνα προπόνησης: οι παίκτες τα βλέπουν όταν δημοσιευτούν
-- ---------------------------------------------------------------------------
create policy "read published plans" on public.club_session_exercises
  for select to authenticated
  using (
    (select private.club_is_member())
    and exists (select 1 from public.club_training_sessions s
                where s.id = club_session_exercises.session_id and s.plan_published)
  );
create trigger club_exercises_set_updated_at
  before update on public.club_exercises
  for each row execute function private.club_set_updated_at();

-- ---------------------------------------------------------------------------
-- Κανονισμός: κάθε μέλος αποδέχεται για τον εαυτό του
-- ---------------------------------------------------------------------------
create policy "members accept rules" on public.club_rule_acceptances
  for insert to authenticated
  with check (profile_id = (select auth.uid()) and (select private.club_is_member()));

-- ---------------------------------------------------------------------------
-- Ανακοινώσεις
-- ---------------------------------------------------------------------------
create policy "post announcements" on public.club_announcements
  for insert to authenticated
  with check (
    author_id = (select auth.uid())
    and ((select private.club_is_admin())
         or ((select private.club_current_level()) in ('coach', 'captain') and audience = 'players'))
  );
create policy "admin edits announcements" on public.club_announcements
  for update to authenticated
  using ((select private.club_is_admin())) with check ((select private.club_is_admin()));
create policy "delete own announcements or admin" on public.club_announcements
  for delete to authenticated
  using (author_id = (select auth.uid()) or (select private.club_is_admin()));

-- ---------------------------------------------------------------------------
-- Εξοπλισμός: ο παίκτης βλέπει μόνο τα δικά του
-- ---------------------------------------------------------------------------
create policy "own or managers read" on public.club_equipment_issues
  for select to authenticated
  using ((select private.club_is_member())
         and (member_id = (select auth.uid()) or (select private.club_is_staff_manager())));

-- ---------------------------------------------------------------------------
-- Πρόγραμμα προπονήσεων
-- ---------------------------------------------------------------------------
create trigger club_training_sessions_set_updated_at
  before update on public.club_training_sessions
  for each row execute function private.club_set_updated_at();

create or replace function private.club_remember_deleted_slot()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if old.template_id is not null and old.slot_date is not null then
    insert into public.club_training_slot_skips (club_id, template_id, slot_date)
    values (old.club_id, old.template_id, old.slot_date)
    on conflict do nothing;
  end if;
  return old;
end;
$$;
create trigger club_training_sessions_remember_deleted_slot
  after delete on public.club_training_sessions
  for each row execute function private.club_remember_deleted_slot();

create or replace function private.club_season_start(at_date date default current_date)
returns date language sql immutable set search_path = '' as $$
  select make_date(
    case when extract(month from at_date) >= 7 then extract(year from at_date)::int
         else extract(year from at_date)::int - 1 end, 7, 1);
$$;

create or replace function private.club_greek_session_label(ts timestamptz)
returns text language sql immutable set search_path = '' as $$
  select (array['Δευτέρα','Τρίτη','Τετάρτη','Πέμπτη','Παρασκευή','Σάββατο','Κυριακή'])
           [extract(isodow from ts at time zone 'Europe/Athens')::int]
         || ' ' || to_char(ts at time zone 'Europe/Athens', 'DD/MM HH24:MI');
$$;

create or replace function private.club_track_session_move()
returns trigger language plpgsql set search_path = '' as $$
begin
  if new.starts_at is distinct from old.starts_at then
    new.original_starts_at := coalesce(old.original_starts_at, old.starts_at);
    new.moved := new.starts_at is distinct from new.original_starts_at;
  end if;
  return new;
end;
$$;
create trigger club_training_sessions_track_move
  before update on public.club_training_sessions
  for each row execute function private.club_track_session_move();

create or replace function private.club_announce_session_change()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if old.ends_at < now() then
    return new;
  end if;
  if new.cancelled and not old.cancelled then
    insert into public.club_announcements (club_id, title, body, audience, author_id)
    values (new.club_id, 'Ακύρωση προπόνησης',
      'Η προπόνηση της ' || private.club_greek_session_label(old.starts_at) || ' ακυρώθηκε.'
        || coalesce(' Αιτία: ' || nullif(trim(new.cancel_reason), ''), ''),
      'players', auth.uid());
  elsif old.cancelled and not new.cancelled then
    insert into public.club_announcements (club_id, title, body, audience, author_id)
    values (new.club_id, 'Η προπόνηση γίνεται κανονικά',
      'Η προπόνηση της ' || private.club_greek_session_label(new.starts_at) || ' γίνεται κανονικά.',
      'players', auth.uid());
  elsif new.starts_at is distinct from old.starts_at and not new.cancelled then
    insert into public.club_announcements (club_id, title, body, audience, author_id)
    values (new.club_id, 'Αλλαγή προπόνησης',
      'Η προπόνηση της ' || private.club_greek_session_label(old.starts_at)
        || ' μεταφέρθηκε στις ' || private.club_greek_session_label(new.starts_at) || '.',
      'players', auth.uid());
  end if;
  return new;
end;
$$;
create trigger club_training_sessions_announce_change
  after update of starts_at, cancelled on public.club_training_sessions
  for each row execute function private.club_announce_session_change();

create or replace function private.club_announce_plan_published()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.plan_published and not old.plan_published
     and new.plan_announced_at is null and new.starts_at > now() then
    new.plan_announced_at := now();
    insert into public.club_announcements (club_id, title, body, audience, author_id)
    values (new.club_id, 'Το πλάνο της προπόνησης',
      'Δημοσιεύτηκε το πλάνο για την προπόνηση της '
        || private.club_greek_session_label(new.starts_at) || '. Δες το στις Προπονήσεις.',
      'players', auth.uid());
  end if;
  return new;
end;
$$;
create trigger club_training_sessions_announce_plan
  before update of plan_published on public.club_training_sessions
  for each row execute function private.club_announce_plan_published();

create or replace function private.club_announce_session_created()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.template_id is null and new.starts_at > now() and not new.cancelled then
    insert into public.club_announcements (club_id, title, body, audience, author_id)
    values (new.club_id, 'Νέα προπόνηση',
      'Προστέθηκε προπόνηση: ' || private.club_greek_session_label(new.starts_at)
        || coalesce(' · ' || nullif(trim(new.place), ''), '') || '.',
      'players', auth.uid());
  end if;
  return new;
end;
$$;
create trigger club_training_sessions_announce_created
  after insert on public.club_training_sessions
  for each row execute function private.club_announce_session_created();

-- ---------------------------------------------------------------------------
-- RPC που καλεί η εφαρμογή
-- ---------------------------------------------------------------------------
create or replace function public.club_generate_training_sessions(from_date date, to_date date)
returns integer language plpgsql set search_path = '' as $$
declare
  created integer;
  my_club uuid := private.club_my_club();
begin
  if not private.club_is_staff_manager() then
    raise exception 'Only a coach or admin can create the schedule' using errcode = '42501';
  end if;
  if to_date < from_date or to_date > from_date + 400 then
    raise exception 'Invalid date range' using errcode = '22023';
  end if;
  insert into public.club_training_sessions (club_id, template_id, slot_date, starts_at, ends_at, place, focus)
  select my_club, t.id, d::date,
    (d::date + t.start_time) at time zone 'Europe/Athens',
    (d::date + t.end_time) at time zone 'Europe/Athens',
    t.place, t.default_focus
  from public.club_training_templates t
  cross join generate_series(from_date, to_date, interval '1 day') as d
  where t.club_id = my_club
    and t.active
    and extract(isodow from d) = t.weekday
    and d::date >= t.valid_from
    and (t.valid_to is null or d::date <= t.valid_to)
    and not exists (select 1 from public.club_training_slot_skips s where s.template_id = t.id and s.slot_date = d::date)
  on conflict (template_id, slot_date) where template_id is not null do nothing;
  get diagnostics created = row_count;
  return created;
end;
$$;

create or replace function public.club_attendance_counts(session_ids uuid[] default null)
returns table (session_id uuid, yes_count int, no_count int, no_reply_count int, late_count int)
language sql stable security definer set search_path = '' as $$
  with me as (select private.club_my_club() as club),
  counted as (
    select p.id from public.club_members p, me
    where p.club_id = me.club and private.club_counts_in_attendance(p)
  ),
  sessions as (
    select s.id from public.club_training_sessions s, me
    where s.club_id = me.club and (session_ids is null or s.id = any (session_ids))
  )
  select
    s.id,
    count(*) filter (where a.response::text in ('yes', 'late'))::int,
    count(*) filter (where a.response::text = 'no')::int,
    ((select count(*) from counted) - count(*) filter (where a.response is not null))::int,
    count(*) filter (where a.response::text = 'late')::int
  from sessions s
  left join public.club_attendance a on a.session_id = s.id and a.profile_id in (select id from counted)
  where private.club_is_member() and private.club_can_view_all_attendance()
  group by s.id;
$$;

create or replace function public.club_player_attendance_stats(p_profile uuid default null)
returns table (
  profile_id uuid, full_name text, shirt_number int, sessions_total int, attended int,
  attendance_pct numeric, last4_total int, last4_attended int, last4_pct numeric,
  current_streak int, last_absence timestamptz, answered int, response_rate numeric,
  no_shows int, matches_played int
)
language plpgsql stable security definer set search_path = '' as $$
declare
  target uuid := p_profile;
  my_club uuid := private.club_my_club();
begin
  if my_club is null then
    return;
  end if;
  if not (private.club_is_staff_manager() or private.club_is_spectator()) then
    target := auth.uid();
  end if;
  return query
  with past as (
    select s.id, s.starts_at from public.club_training_sessions s
    where s.club_id = my_club and not s.cancelled and s.ends_at < now()
      and s.starts_at >= private.club_season_start()
  ),
  players as (
    select p.id, p.full_name, p.shirt_number from public.club_members p
    where p.club_id = my_club and private.club_counts_in_attendance(p) and (target is null or p.id = target)
  ),
  grid as (
    select pl.id as pid, ps.id as sid, ps.starts_at, a.response::text as response, a.present, a.responded_at
    from players pl cross join past ps
    left join public.club_attendance a on a.session_id = ps.id and a.profile_id = pl.id
  ),
  ranked as (
    select g.*,
           sum(case when coalesce(g.present, false) then 0 else 1 end)
             over (partition by g.pid order by g.starts_at desc
                   rows between unbounded preceding and current row) as misses_so_far
    from grid g
  )
  select
    pl.id, pl.full_name, pl.shirt_number,
    count(r.sid)::int,
    count(*) filter (where r.present)::int,
    round(100.0 * count(*) filter (where r.present) / nullif(count(r.sid), 0), 1),
    count(*) filter (where r.starts_at >= now() - interval '28 days')::int,
    count(*) filter (where r.present and r.starts_at >= now() - interval '28 days')::int,
    round(100.0 * count(*) filter (where r.present and r.starts_at >= now() - interval '28 days')
          / nullif(count(*) filter (where r.starts_at >= now() - interval '28 days'), 0), 1),
    count(*) filter (where r.misses_so_far = 0)::int,
    max(r.starts_at) filter (where r.present = false),
    count(*) filter (where r.response is not null and (r.responded_at is null or r.responded_at <= r.starts_at))::int,
    round(100.0 * count(*) filter (where r.response is not null
                                     and (r.responded_at is null or r.responded_at <= r.starts_at))
          / nullif(count(r.sid), 0), 1),
    count(*) filter (where r.response in ('yes', 'late') and r.present = false)::int,
    (select count(*) from public.club_squad_calls sc where sc.profile_id = pl.id and sc.played)::int
  from players pl
  left join ranked r on r.pid = pl.id
  group by pl.id, pl.full_name, pl.shirt_number
  order by pl.full_name;
end;
$$;

create or replace function public.club_team_session_attendance()
returns table (session_id uuid, starts_at timestamptz, weekday int, present int, expected int, pct numeric)
language plpgsql stable security definer set search_path = '' as $$
declare
  my_club uuid := private.club_my_club();
begin
  if not (private.club_is_staff_manager() or private.club_is_spectator()) then
    raise exception 'Only a coach or admin can see team statistics' using errcode = '42501';
  end if;
  return query
  with counted as (
    select p.id from public.club_members p where p.club_id = my_club and private.club_counts_in_attendance(p)
  )
  select
    s.id, s.starts_at,
    extract(isodow from s.starts_at at time zone 'Europe/Athens')::int,
    (select count(*) from public.club_attendance a
      where a.session_id = s.id and a.present and a.profile_id in (select id from counted))::int,
    (select count(*) from counted)::int,
    round(100.0 * (select count(*) from public.club_attendance a
                    where a.session_id = s.id and a.present and a.profile_id in (select id from counted))
          / nullif((select count(*) from counted), 0), 1)
  from public.club_training_sessions s
  where s.club_id = my_club and not s.cancelled and s.ends_at < now()
    and s.starts_at >= private.club_season_start()
  order by s.starts_at;
end;
$$;

create or replace function public.club_team_average_attendance()
returns table (season_pct numeric, last4_pct numeric)
language sql stable security definer set search_path = '' as $$
  with me as (select private.club_my_club() as club),
  counted as (
    select p.id from public.club_members p, me where p.club_id = me.club and private.club_counts_in_attendance(p)
  ),
  past as (
    select s.id, s.starts_at from public.club_training_sessions s, me
    where s.club_id = me.club and not s.cancelled and s.ends_at < now() and s.starts_at >= private.club_season_start()
  ),
  cells as (
    select ps.starts_at, a.present
    from past ps cross join counted c
    left join public.club_attendance a on a.session_id = ps.id and a.profile_id = c.id
  )
  select
    round(100.0 * count(*) filter (where present) / nullif(count(*), 0), 1),
    round(100.0 * count(*) filter (where present and starts_at >= now() - interval '28 days')
          / nullif(count(*) filter (where starts_at >= now() - interval '28 days'), 0), 1)
  from cells
  where private.club_is_member();
$$;

create or replace function public.club_publish_rules_version(new_version text)
returns uuid language plpgsql set search_path = '' as $$
declare
  old_id uuid;
  new_id uuid;
  my_club uuid := private.club_my_club();
begin
  if not private.club_is_admin() then
    raise exception 'Only an admin can publish the rules' using errcode = '42501';
  end if;
  if coalesce(trim(new_version), '') = '' then
    raise exception 'A version label is required' using errcode = '22023';
  end if;
  select id into old_id from public.club_rules_versions where club_id = my_club and is_current;
  insert into public.club_rules_versions (club_id, version, is_current)
  values (my_club, trim(new_version), false) returning id into new_id;
  insert into public.club_rule_sections (club_id, version_id, sort_order, title, body)
  select my_club, new_id, sort_order, title, body from public.club_rule_sections where version_id = old_id;
  update public.club_rules_versions set is_current = false where id = old_id;
  update public.club_rules_versions set is_current = true, published_at = now() where id = new_id;
  return new_id;
end;
$$;

create or replace function public.club_save_lineup(p_match_id uuid, p_formation text, p_starters jsonb, p_subs uuid[])
returns void language plpgsql security invoker set search_path = '' as $$
declare
  v_starters uuid[];
  v_subs     uuid[] := coalesce(p_subs, '{}');
  my_club    uuid := private.club_my_club();
begin
  if not private.club_is_staff_manager() then
    raise exception 'Μόνο ο προπονητής ή ο διαχειριστής ορίζει την ενδεκάδα' using errcode = '42501';
  end if;
  if not exists (select 1 from public.matches m where m.id = p_match_id
                 and (m.home_club_id = my_club or m.away_club_id = my_club)) then
    raise exception 'Ο αγώνας δεν είναι της ομάδας σου' using errcode = '42501';
  end if;
  if jsonb_typeof(coalesce(p_starters, '[]'::jsonb)) <> 'array' then
    raise exception 'p_starters must be a JSON array' using errcode = '22023';
  end if;
  select coalesce(array_agg((e ->> 'profile_id')::uuid), '{}') into v_starters
    from jsonb_array_elements(coalesce(p_starters, '[]'::jsonb)) e;
  if cardinality(v_starters) > 11 then
    raise exception 'Η αρχική ενδεκάδα έχει το πολύ 11 παίκτες' using errcode = '22023';
  end if;
  if v_starters && v_subs then
    raise exception 'Ένας παίκτης δεν μπορεί να είναι και βασικός και αλλαγή' using errcode = '22023';
  end if;
  delete from public.club_squad_calls
   where match_id = p_match_id and not (profile_id = any (v_starters || v_subs));
  insert into public.club_squad_calls (club_id, match_id, profile_id, slot, pos_x, pos_y)
  select my_club, p_match_id, (e ->> 'profile_id')::uuid, e ->> 'slot', (e ->> 'x')::real, (e ->> 'y')::real
    from jsonb_array_elements(coalesce(p_starters, '[]'::jsonb)) e
  on conflict (match_id, profile_id) do update
    set slot = excluded.slot, pos_x = excluded.pos_x, pos_y = excluded.pos_y;
  insert into public.club_squad_calls (club_id, match_id, profile_id)
  select my_club, p_match_id, s from unnest(v_subs) s
  on conflict (match_id, profile_id) do update set slot = null, pos_x = null, pos_y = null;
  insert into public.club_match_info (club_id, match_id, formation)
  values (my_club, p_match_id, nullif(p_formation, ''))
  on conflict (club_id, match_id) do update set formation = excluded.formation;
end;
$$;

do $$
declare f text;
begin
  foreach f in array array[
    'club_generate_training_sessions(date, date)', 'club_attendance_counts(uuid[])',
    'club_player_attendance_stats(uuid)', 'club_team_session_attendance()', 'club_team_average_attendance()',
    'club_publish_rules_version(text)', 'club_save_lineup(uuid, text, jsonb, uuid[])'
  ] loop
    execute format('revoke execute on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- Στατιστικά (views με τα δικαιώματα του χρήστη)
-- ---------------------------------------------------------------------------
create view public.club_member_stats with (security_invoker = true) as
select
  p.id as profile_id,
  (select count(*) from public.club_squad_calls sc where sc.profile_id = p.id and sc.played)::int as matches_played,
  (select count(*) from public.club_match_events e where e.profile_id = p.id and e.type = 'goal')::int as goals,
  (select count(*) from public.club_match_events e where e.profile_id = p.id and e.type = 'assist')::int as assists
from public.club_members p;

create view public.club_member_discipline with (security_invoker = true) as
with running as (
  select c.profile_id, c.type, m.kickoff,
    count(*) filter (where c.type = 'yellow') over (
      partition by c.profile_id order by m.kickoff, c.minute, c.created_at
      rows between unbounded preceding and current row) as yellows_so_far
  from public.club_cards c
  join public.matches m on m.id = c.match_id
),
last_trigger as (
  select r.profile_id, max(r.kickoff) as kickoff
  from running r
  join public.club_members p on p.id = r.profile_id
  join public.club_settings s on s.club_id = p.club_id
  where r.type = 'red' or (r.type = 'yellow' and r.yellows_so_far % s.yellows_per_suspension = 0)
  group by r.profile_id
),
totals as (
  select profile_id,
    count(*) filter (where type = 'yellow')::int as yellows,
    count(*) filter (where type = 'red')::int as reds
  from public.club_cards group by profile_id
)
select
  p.id as profile_id,
  coalesce(t.yellows, 0) as yellows,
  coalesce(t.reds, 0) as reds,
  (s.yellows_per_suspension - coalesce(t.yellows, 0) % s.yellows_per_suspension) as yellows_until_suspension,
  coalesce(
    lt.kickoff is not null
    and not exists (
      select 1 from public.matches m
      where (m.home_club_id = p.club_id or m.away_club_id = p.club_id)
        and m.home_score is not null and m.kickoff > lt.kickoff),
    false) as is_suspended
from public.club_members p
join public.club_settings s on s.club_id = p.club_id
left join totals t on t.profile_id = p.id
left join last_trigger lt on lt.profile_id = p.id;

create view public.club_member_season_stats with (security_invoker = true) as
select x.profile_id, x.season,
  sum(x.played)::int as matches_played, sum(x.goals)::int as goals, sum(x.assists)::int as assists,
  sum(x.yellows)::int as yellows, sum(x.reds)::int as reds
from (
  select sc.profile_id, se.name as season, 1 as played, 0 as goals, 0 as assists, 0 as yellows, 0 as reds
  from public.club_squad_calls sc
  join public.matches m on m.id = sc.match_id
  join public.competitions c on c.id = m.competition_id
  join public.seasons se on se.id = c.season_id
  where sc.played
  union all
  select e.profile_id, se.name, 0, (e.type = 'goal')::int, (e.type = 'assist')::int, 0, 0
  from public.club_match_events e
  join public.matches m on m.id = e.match_id
  join public.competitions c on c.id = m.competition_id
  join public.seasons se on se.id = c.season_id
  union all
  select k.profile_id, se.name, 0, 0, 0, (k.type = 'yellow')::int, (k.type = 'red')::int
  from public.club_cards k
  join public.matches m on m.id = k.match_id
  join public.competitions c on c.id = m.competition_id
  join public.seasons se on se.id = c.season_id
) x
group by x.profile_id, x.season;

revoke all on public.club_member_stats, public.club_member_discipline, public.club_member_season_stats from anon;
grant select on public.club_member_stats, public.club_member_discipline, public.club_member_season_stats to authenticated;
