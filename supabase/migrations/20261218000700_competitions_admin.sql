-- Η Ένωση φτιάχνει κάθε σεζόν τα πρωταθλήματα, το κύπελλο και τον κανονισμό της.

alter table public.competitions
  add column if not exists kind text not null default 'league' check (kind in ('league', 'cup'));

alter table public.seasons
  add column if not exists regulations text,
  add column if not exists created_at timestamptz not null default now();

-- Ομάδες που συμμετέχουν σε κάθε διοργάνωση
create table if not exists public.competition_clubs (
  competition_id uuid not null references public.competitions (id) on delete cascade,
  club_id uuid not null references public.clubs (id) on delete cascade,
  primary key (competition_id, club_id)
);
create index if not exists competition_clubs_club_idx on public.competition_clubs (club_id);
alter table public.competition_clubs enable row level security;

create policy "competition clubs public read" on public.competition_clubs for select using (true);
create policy "competition clubs admin write" on public.competition_clubs for all to authenticated
  using ((select private.is_super_admin()) or private.my_union_admin_of(
    (select s.union_id from public.competitions c join public.seasons s on s.id = c.season_id where c.id = competition_id)))
  with check (
    -- το σωματείο πρέπει να ανήκει στην ίδια Ένωση με τη διοργάνωση
    exists (select 1 from public.competitions c join public.seasons s on s.id = c.season_id
            join public.clubs cl on cl.union_id = s.union_id
            where c.id = competition_id and cl.id = club_id)
    and ((select private.is_super_admin()) or private.my_union_admin_of(
      (select s.union_id from public.competitions c join public.seasons s on s.id = c.season_id where c.id = competition_id))));

-- Μία τρέχουσα σεζόν ανά Ένωση
create or replace function private.one_current_season()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.is_current then
    update public.seasons set is_current = false where union_id = new.union_id and id <> new.id and is_current;
  end if;
  return new;
end $$;
drop trigger if exists one_current_season on public.seasons;
create trigger one_current_season after insert or update of is_current on public.seasons
  for each row when (new.is_current) execute function private.one_current_season();
