-- Υποδομές (ακαδημίες): τρίτο είδος διοργάνωσης με ηλικιακή κατηγορία.
alter table public.competitions drop constraint if exists competitions_kind_check;
alter table public.competitions add constraint competitions_kind_check check (kind in ('league', 'cup', 'youth'));
alter table public.competitions add column if not exists age_group text;
