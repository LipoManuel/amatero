-- =============================================================================
-- Σωματεία: η εφαρμογή του Αστέρα Ιτέας για κάθε σωματείο του Amatero.
-- Κάθε πίνακας έχει club_id· ένα μέλος βλέπει και γράφει μόνο στο σωματείο του
-- (RESTRICTIVE policy σε κάθε πίνακα). Οι αγώνες, οι αντίπαλοι και η βαθμολογία
-- έρχονται από την ΕΠΣ (public.matches, public.clubs, public.standings).
-- =============================================================================

grant usage on schema private to authenticated;

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type public.club_level as enum ('admin', 'coach', 'captain', 'player', 'staff', 'spectator');
create type public.club_rsvp as enum ('yes', 'no', 'late');
create type public.club_card_type as enum ('yellow', 'red');
create type public.club_audience as enum ('all', 'players');
create type public.club_match_event_type as enum ('goal', 'assist');
create type public.club_exercise_category as enum
  ('warmup', 'technique', 'tactics', 'fitness', 'set_pieces', 'goalkeepers', 'cooldown');
create type public.club_exercise_intensity as enum ('low', 'medium', 'high');
create type public.club_exercise_media as enum ('none', 'youtube', 'image');

-- ---------------------------------------------------------------------------
-- Μέλη σωματείου (οι "profiles" του Αστέρα)
-- ---------------------------------------------------------------------------
create table public.club_members (
  id                    uuid primary key references public.profiles (id) on delete cascade,
  club_id               uuid not null references public.clubs (id) on delete cascade,
  full_name             text not null default '',
  title                 text,
  level                 public.club_level not null default 'player',
  shirt_number          int check (shirt_number between 1 and 99),
  position              text check (position in (
                          'goalkeeper',
                          'defender', 'centre_back', 'full_back',
                          'midfielder', 'defensive_midfielder', 'central_midfielder', 'attacking_midfielder',
                          'forward', 'winger', 'striker')),
  phone                 text,
  email                 text,
  is_injured            boolean not null default false,
  active                boolean not null default true,
  created_at            timestamptz not null default now(),
  must_change_password  boolean not null default false,
  height_cm             int check (height_cm between 120 and 230),
  weight_kg             int check (weight_kg between 35 and 160),
  preferred_foot        text check (preferred_foot in ('right', 'left', 'both')),
  joined_on             date default current_date,
  favourite_positions   text[] not null default '{}' check (favourite_positions <@ array[
                          'goalkeeper', 'centre_back', 'full_back', 'defensive_midfielder',
                          'central_midfielder', 'attacking_midfielder', 'winger', 'striker']::text[]),
  alternative_positions text[] not null default '{}' check (alternative_positions <@ array[
                          'goalkeeper', 'centre_back', 'full_back', 'defensive_midfielder',
                          'central_midfielder', 'attacking_midfielder', 'winger', 'striker']::text[]),
  photo_path            text
);
create index club_members_club_idx on public.club_members (club_id);
create unique index club_members_shirt_number_key
  on public.club_members (club_id, shirt_number)
  where active and shirt_number is not null;

-- ---------------------------------------------------------------------------
-- Βοηθητικές συναρτήσεις (SECURITY DEFINER: διαβάζουν club_members χωρίς RLS)
-- ---------------------------------------------------------------------------
create or replace function private.club_my_club()
returns uuid language sql stable security definer set search_path = '' as $$
  select club_id from public.club_members where id = auth.uid() and active;
$$;

create or replace function private.club_current_level()
returns public.club_level language sql stable security definer set search_path = '' as $$
  select level from public.club_members where id = auth.uid() and active;
$$;

create or replace function private.club_is_member()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.club_members where id = auth.uid() and active);
$$;

create or replace function private.club_is_admin()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(private.club_current_level() = 'admin', false);
$$;

create or replace function private.club_is_staff_manager()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(private.club_current_level() in ('admin', 'coach'), false);
$$;

create or replace function private.club_is_spectator()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(private.club_current_level()::text = 'spectator', false);
$$;

create or replace function private.club_can_view_all_attendance()
returns boolean language sql stable security definer set search_path = '' as $$
  select coalesce(private.club_current_level()::text in ('admin', 'coach', 'captain', 'spectator'), false);
$$;

create or replace function private.club_is_client_request()
returns boolean language sql stable set search_path = '' as $$
  select current_user in ('anon', 'authenticated');
$$;

create or replace function private.club_set_updated_at()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

do $$
declare f text;
begin
  foreach f in array array['club_my_club()', 'club_current_level()', 'club_is_member()', 'club_is_admin()',
    'club_is_staff_manager()', 'club_is_spectator()', 'club_can_view_all_attendance()', 'club_is_client_request()'] loop
    execute format('revoke execute on function private.%s from public, anon', f);
    execute format('grant execute on function private.%s to authenticated', f);
  end loop;
end $$;

-- Ποιος μετράει στις παρουσίες.
create or replace function private.club_counts_in_attendance(p public.club_members)
returns boolean language sql immutable set search_path = '' as $$
  select p.active and p.shirt_number is not null and p.level::text not in ('staff', 'spectator');
$$;

-- ---------------------------------------------------------------------------
-- Ρυθμίσεις σωματείου (μία γραμμή ανά σωματείο)
-- ---------------------------------------------------------------------------
create table public.club_settings (
  club_id                uuid primary key default private.club_my_club() references public.clubs (id) on delete cascade,
  yellows_per_suspension int not null default 5 check (yellows_per_suspension > 0),
  rsvp_lock_hours        int not null default 2 check (rsvp_lock_hours between 0 and 48),
  match_rsvp_lock_hours  int not null default 3 check (match_rsvp_lock_hours between 0 and 48)
);

-- ---------------------------------------------------------------------------
-- Ό,τι κρατάει το σωματείο για κάθε επίσημο αγώνα του
-- ---------------------------------------------------------------------------
create table public.club_match_info (
  club_id         uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  match_id        uuid not null references public.matches (id) on delete cascade,
  meet_time       timestamptz,
  squad_published boolean not null default false,
  formation       text check (formation is null or formation ~ '^[1-6](-[1-6]){1,3}$'),
  primary key (club_id, match_id)
);
create index club_match_info_match_idx on public.club_match_info (match_id);

create table public.club_squad_calls (
  club_id    uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  match_id   uuid not null references public.matches (id) on delete cascade,
  profile_id uuid not null references public.club_members (id) on delete cascade,
  played     boolean not null default false,
  slot       text check (slot is null or slot in (
               'goalkeeper', 'centre_back', 'full_back', 'defensive_midfielder',
               'central_midfielder', 'attacking_midfielder', 'winger', 'striker')),
  pos_x      real,
  pos_y      real,
  primary key (match_id, profile_id),
  constraint club_squad_calls_spot_check check (
    (slot is null and pos_x is null and pos_y is null)
    or (slot is not null and pos_x between 0 and 1 and pos_y between 0 and 1))
);
create index club_squad_calls_profile_idx on public.club_squad_calls (profile_id);
create index club_squad_calls_club_idx on public.club_squad_calls (club_id);

create table public.club_cards (
  id         uuid primary key default gen_random_uuid(),
  club_id    uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  profile_id uuid not null references public.club_members (id) on delete cascade,
  match_id   uuid not null references public.matches (id) on delete cascade,
  minute     int  not null check (minute between 1 and 130),
  type       public.club_card_type not null,
  reason     text not null,
  note       text,
  created_by uuid references public.club_members (id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);
create index club_cards_profile_idx on public.club_cards (profile_id);
create index club_cards_match_idx on public.club_cards (match_id);
create index club_cards_club_idx on public.club_cards (club_id);

create table public.club_match_events (
  id         uuid primary key default gen_random_uuid(),
  club_id    uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  match_id   uuid not null references public.matches (id) on delete cascade,
  profile_id uuid not null references public.club_members (id) on delete cascade,
  type       public.club_match_event_type not null,
  minute     int check (minute between 1 and 130),
  created_by uuid references public.club_members (id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);
create index club_match_events_match_idx on public.club_match_events (match_id);
create index club_match_events_profile_idx on public.club_match_events (profile_id);
create index club_match_events_club_idx on public.club_match_events (club_id);

create table public.club_match_attendance (
  club_id      uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  match_id     uuid not null references public.matches (id) on delete cascade,
  profile_id   uuid not null references public.club_members (id) on delete cascade,
  response     text check (response in ('yes', 'no')),
  responded_at timestamptz,
  updated_at   timestamptz not null default now(),
  primary key (match_id, profile_id)
);
create index club_match_attendance_profile_idx on public.club_match_attendance (profile_id);
create index club_match_attendance_club_idx on public.club_match_attendance (club_id);

-- ---------------------------------------------------------------------------
-- Προπονήσεις
-- ---------------------------------------------------------------------------
create table public.club_training_templates (
  id            uuid primary key default gen_random_uuid(),
  club_id       uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  weekday       smallint not null check (weekday between 1 and 7),
  start_time    time not null,
  end_time      time not null,
  place         text not null,
  default_focus text,
  valid_from    date not null default current_date,
  valid_to      date,
  active        boolean not null default true,
  created_by    uuid references public.club_members (id) on delete set null default auth.uid(),
  created_at    timestamptz not null default now(),
  constraint club_training_templates_end_after_start check (end_time > start_time),
  constraint club_training_templates_valid_range check (valid_to is null or valid_to >= valid_from)
);
create index club_training_templates_club_idx on public.club_training_templates (club_id);

create table public.club_training_sessions (
  id                 uuid primary key default gen_random_uuid(),
  club_id            uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  starts_at          timestamptz not null,
  ends_at            timestamptz not null,
  place              text not null,
  focus              text,
  coach_note         text,
  cancelled          boolean not null default false,
  created_by         uuid references public.club_members (id) on delete set null default auth.uid(),
  created_at         timestamptz not null default now(),
  template_id        uuid references public.club_training_templates (id) on delete set null,
  slot_date          date,
  original_starts_at timestamptz,
  moved              boolean not null default false,
  cancel_reason      text,
  plan_published     boolean not null default false,
  updated_at         timestamptz not null default now(),
  bring_notes        text,
  plan_announced_at  timestamptz,
  constraint club_training_sessions_ends_after_start check (ends_at > starts_at)
);
create index club_training_sessions_club_idx on public.club_training_sessions (club_id, starts_at);
create unique index club_training_sessions_template_slot_key
  on public.club_training_sessions (template_id, slot_date)
  where template_id is not null;

create table public.club_training_slot_skips (
  club_id     uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  template_id uuid not null references public.club_training_templates (id) on delete cascade,
  slot_date   date not null,
  primary key (template_id, slot_date)
);

create table public.club_attendance (
  club_id      uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  session_id   uuid not null references public.club_training_sessions (id) on delete cascade,
  profile_id   uuid not null references public.club_members (id) on delete cascade,
  response     public.club_rsvp,
  present      boolean,
  updated_at   timestamptz not null default now(),
  responded_at timestamptz,
  late_eta     time,
  primary key (session_id, profile_id)
);
create index club_attendance_profile_idx on public.club_attendance (profile_id);
create index club_attendance_club_idx on public.club_attendance (club_id);

create table public.club_attendance_reasons (
  club_id    uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  session_id uuid not null references public.club_training_sessions (id) on delete cascade,
  profile_id uuid not null references public.club_members (id) on delete cascade,
  reason     text not null check (reason in ('injury', 'work', 'school', 'personal', 'other')),
  comment    text,
  updated_at timestamptz not null default now(),
  primary key (session_id, profile_id)
);
create index club_attendance_reasons_club_idx on public.club_attendance_reasons (club_id);

create table public.club_exercises (
  id           uuid primary key default gen_random_uuid(),
  club_id      uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  name         text not null,
  category     public.club_exercise_category not null,
  description  text not null default '',
  purpose      text not null default '',
  benefits     text not null default '',
  duration_min int  not null default 15 check (duration_min between 1 and 180),
  min_players  int  not null default 1 check (min_players >= 1),
  max_players  int  check (max_players is null or max_players >= min_players),
  intensity    public.club_exercise_intensity not null default 'medium',
  equipment    text,
  media_type   public.club_exercise_media not null default 'none',
  youtube_url  text,
  image_path   text,
  archived     boolean not null default false,
  created_by   uuid references public.club_members (id) on delete set null default auth.uid(),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  constraint club_exercises_media_consistent check (
    (media_type = 'youtube' and youtube_url is not null)
    or (media_type = 'image' and image_path is not null)
    or media_type = 'none')
);
create index club_exercises_club_idx on public.club_exercises (club_id, category) where not archived;

create table public.club_session_exercises (
  id           uuid primary key default gen_random_uuid(),
  club_id      uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  session_id   uuid not null references public.club_training_sessions (id) on delete cascade,
  exercise_id  uuid not null references public.club_exercises (id) on delete restrict,
  sort_order   int  not null default 0,
  duration_min int  check (duration_min is null or duration_min between 1 and 180),
  notes        text
);
create index club_session_exercises_session_idx on public.club_session_exercises (session_id, sort_order);
create index club_session_exercises_exercise_idx on public.club_session_exercises (exercise_id);

-- ---------------------------------------------------------------------------
-- Κανονισμός, ανακοινώσεις
-- ---------------------------------------------------------------------------
create table public.club_rules_versions (
  id           uuid primary key default gen_random_uuid(),
  club_id      uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  version      text not null,
  published_at timestamptz not null default now(),
  is_current   boolean not null default false,
  unique (club_id, version)
);
create unique index club_rules_versions_one_current on public.club_rules_versions (club_id) where is_current;

create table public.club_rule_sections (
  id         uuid primary key default gen_random_uuid(),
  club_id    uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  version_id uuid not null references public.club_rules_versions (id) on delete cascade,
  sort_order int  not null,
  title      text not null,
  body       text not null,
  unique (version_id, sort_order)
);

create table public.club_rule_acceptances (
  club_id     uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  profile_id  uuid not null references public.club_members (id) on delete cascade,
  version_id  uuid not null references public.club_rules_versions (id) on delete cascade,
  accepted_at timestamptz not null default now(),
  primary key (profile_id, version_id)
);
create index club_rule_acceptances_version_idx on public.club_rule_acceptances (version_id);

create table public.club_announcements (
  id         uuid primary key default gen_random_uuid(),
  club_id    uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  title      text not null,
  body       text not null default '',
  audience   public.club_audience not null default 'all',
  author_id  uuid references public.club_members (id) on delete set null default auth.uid(),
  created_at timestamptz not null default now()
);
create index club_announcements_club_idx on public.club_announcements (club_id, created_at desc);

-- ---------------------------------------------------------------------------
-- Εξοπλισμός
-- ---------------------------------------------------------------------------
create table public.club_equipment_items (
  id          uuid primary key default gen_random_uuid(),
  club_id     uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  name        text not null check (length(trim(name)) > 0),
  description text,
  archived    boolean not null default false,
  sort_order  int not null default 0,
  created_at  timestamptz not null default now()
);
create unique index club_equipment_items_name_key on public.club_equipment_items (club_id, lower(trim(name)));

create table public.club_equipment_issues (
  id          uuid primary key default gen_random_uuid(),
  club_id     uuid not null default private.club_my_club() references public.clubs (id) on delete cascade,
  item_id     uuid not null references public.club_equipment_items (id) on delete restrict,
  member_id   uuid not null references public.club_members (id) on delete cascade,
  quantity    int not null default 1 check (quantity > 0),
  size        text,
  note        text,
  given_on    date not null default current_date,
  returned_on date,
  created_by  uuid references public.club_members (id) on delete set null default auth.uid(),
  created_at  timestamptz not null default now(),
  constraint club_equipment_issues_returned_after_given check (returned_on is null or returned_on >= given_on)
);
create index club_equipment_issues_member_idx on public.club_equipment_issues (member_id);
create index club_equipment_issues_item_idx on public.club_equipment_issues (item_id);
