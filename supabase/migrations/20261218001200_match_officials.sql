-- Τριάδα διαιτησίας (διαιτητής + 2 βοηθοί), προαιρετικά γιατρός και παρατηρητής αγώνα.
alter table public.matches
  add column if not exists ar1_id uuid references public.profiles(id) on delete set null,
  add column if not exists ar2_id uuid references public.profiles(id) on delete set null,
  add column if not exists doctor text,
  add column if not exists observer text;
create index if not exists matches_ar1_idx on public.matches(ar1_id);
create index if not exists matches_ar2_idx on public.matches(ar2_id);
alter table public.matches drop constraint if exists matches_officials_distinct;
alter table public.matches add constraint matches_officials_distinct check (
  (referee_id is null or (referee_id is distinct from ar1_id and referee_id is distinct from ar2_id))
  and (ar1_id is null or ar1_id is distinct from ar2_id));
