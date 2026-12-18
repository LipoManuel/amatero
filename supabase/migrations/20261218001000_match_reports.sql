-- Φύλλο αγώνα: η Ένωση ορίζει διαιτητή, ο διαιτητής καταχωρεί ημίχρονο και τελικό.

alter table public.matches
  add column if not exists referee_id uuid references public.profiles (id) on delete set null,
  add column if not exists ht_home int check (ht_home >= 0),
  add column if not exists ht_away int check (ht_away >= 0),
  -- report: {"goals":[{"team":"home|away","minute":12,"player":"..."}],
  --          "cards":[{"team":"home|away","minute":40,"player":"...","color":"yellow|red"}],
  --          "notes":"..."}
  add column if not exists report jsonb not null default '{}'::jsonb,
  add column if not exists report_status text not null default 'none' check (report_status in ('none', 'halftime', 'final')),
  add column if not exists report_submitted_at timestamptz;
create index if not exists matches_referee_idx on public.matches (referee_id);

-- Ο διαιτητής δεν αγγίζει απευθείας τον πίνακα. Υποβάλλει μόνο μέσα από αυτή τη function,
-- και μόνο για αγώνες που του έχουν ανατεθεί και δεν έχουν οριστικοποιηθεί.
create or replace function public.submit_match_report(
  p_match uuid, p_stage text, p_ht_home int, p_ht_away int,
  p_home int default null, p_away int default null, p_report jsonb default '{}'::jsonb)
returns void
language plpgsql security definer set search_path = ''
as $$
declare m public.matches; me public.profiles;
begin
  select * into me from public.profiles where id = (select auth.uid());
  if me.id is null or me.role <> 'referee' or me.status <> 'approved' then
    raise exception 'Μόνο εγκεκριμένοι διαιτητές υποβάλλουν φύλλο αγώνα';
  end if;
  select * into m from public.matches where id = p_match for update;
  if m.id is null then raise exception 'Δεν βρέθηκε ο αγώνας'; end if;
  if m.referee_id is distinct from me.id then raise exception 'Ο αγώνας δεν σου έχει ανατεθεί'; end if;
  if m.report_status = 'final' then raise exception 'Το φύλλο αγώνα έχει ήδη οριστικοποιηθεί. Για αλλαγή επικοινώνησε με την Ένωση.'; end if;
  if p_ht_home is null or p_ht_away is null or p_ht_home < 0 or p_ht_away < 0 then
    raise exception 'Συμπλήρωσε το σκορ του ημιχρόνου';
  end if;

  if p_stage = 'halftime' then
    update public.matches set ht_home = p_ht_home, ht_away = p_ht_away, report_status = 'halftime',
      report = coalesce(p_report, '{}'::jsonb), report_submitted_at = now()
    where id = p_match;
  elsif p_stage = 'final' then
    if p_home is null or p_away is null or p_home < 0 or p_away < 0 then
      raise exception 'Συμπλήρωσε το τελικό σκορ';
    end if;
    if p_home < p_ht_home or p_away < p_ht_away then
      raise exception 'Το τελικό σκορ δεν μπορεί να είναι μικρότερο από του ημιχρόνου';
    end if;
    update public.matches set ht_home = p_ht_home, ht_away = p_ht_away, home_score = p_home, away_score = p_away,
      status = 'finished', report_status = 'final', report = coalesce(p_report, '{}'::jsonb), report_submitted_at = now()
    where id = p_match;
  else
    raise exception 'Άγνωστο στάδιο';
  end if;
end;
$$;
revoke execute on function public.submit_match_report(uuid, text, int, int, int, int, jsonb) from public, anon;
grant execute on function public.submit_match_report(uuid, text, int, int, int, int, jsonb) to authenticated;
