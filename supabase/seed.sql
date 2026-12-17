-- Ενδεικτικά δεδομένα για δοκιμή: ΕΠΣ Φωκίδας, Α΄ Κατηγορία 2026–27, 10 ομάδες, 9η και 10η αγωνιστική.
-- Τα σκορ είναι δοκιμαστικά.
with u as (
  insert into public.unions (name, slug, region) values ('ΕΠΣ Φωκίδας', 'fokida', 'Φωκίδα') returning id
), s as (
  insert into public.seasons (union_id, name, is_current) select id, '2026–27', true from u returning id
), c as (
  insert into public.competitions (season_id, name, category, sort_order) select id, 'Α΄ Κατηγορία', 'Ανδρών', 1 from s returning id
), cl as (
  insert into public.clubs (union_id, name, home_ground)
  select u.id, t.name, 'Δ.Γ. ' || t.gen from u, (values
    ('Άμφισσα','Άμφισσας'),('Ιτέα','Ιτέας'),('Γαλαξίδι','Γαλαξιδίου'),('Δεσφίνα','Δεσφίνας'),('Λιδωρίκι','Λιδωρικίου'),
    ('Κίρρα','Κίρρας'),('Δελφοί','Δελφών'),('Χρισσό','Χρισσού'),('Γραβιά','Γραβιάς'),('Ευπάλιο','Ευπαλίου')) as t(name, gen)
  returning id, name, home_ground
)
insert into public.matches (competition_id, matchday, kickoff, venue, home_club_id, away_club_id, home_score, away_score, status)
select c.id, m.md, m.ko::timestamptz, h.home_ground, h.id, a.id, m.hs, m.aws, m.st::public.match_status
from c, (values
  (9,'2026-12-12 15:00+02','Άμφισσα','Γραβιά',3,1,'finished'),
  (9,'2026-12-12 15:00+02','Ιτέα','Δεσφίνα',2,2,'finished'),
  (9,'2026-12-13 15:00+02','Γαλαξίδι','Χρισσό',1,0,'finished'),
  (9,'2026-12-13 15:00+02','Λιδωρίκι','Ευπάλιο',2,1,'finished'),
  (9,'2026-12-13 15:00+02','Δελφοί','Κίρρα',0,0,'finished'),
  (10,'2026-12-19 14:30+02','Γραβιά','Ιτέα',null,null,'scheduled'),
  (10,'2026-12-19 15:00+02','Χρισσό','Λιδωρίκι',null,null,'scheduled'),
  (10,'2026-12-20 14:30+02','Δεσφίνα','Άμφισσα',null,null,'scheduled'),
  (10,'2026-12-20 15:00+02','Ευπάλιο','Δελφοί',null,null,'scheduled'),
  (10,'2026-12-20 15:00+02','Κίρρα','Γαλαξίδι',null,null,'scheduled')
) as m(md, ko, hn, an, hs, aws, st)
join cl h on h.name = m.hn
join cl a on a.name = m.an;
