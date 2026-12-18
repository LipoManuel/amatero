-- Κλήρωση και Final Four.
--  * matches.stage: league (κανονική φάση), semi (ημιτελικός), final (τελικός).
--  * competitions.settings: ρυθμίσεις διοργάνωσης, π.χ. για το κύπελλο
--    {"final_four": "top4"} ή {"final_four": "top3_plus_one", "extra_club_id": "..."}.
--  * Η βαθμολογία μετρά μόνο την κανονική φάση.

alter table public.matches
  add column if not exists stage text not null default 'league' check (stage in ('league', 'semi', 'final'));

alter table public.competitions
  add column if not exists settings jsonb not null default '{}'::jsonb;

create or replace view public.standings with (security_invoker = true) as
with rows as (
  select competition_id, home_club_id as club_id, home_score as gf, away_score as ga
    from public.matches where status = 'finished' and stage = 'league'
  union all
  select competition_id, away_club_id, away_score, home_score
    from public.matches where status = 'finished' and stage = 'league'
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
