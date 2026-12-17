-- Οι βοηθητικές functions των policies μεταφέρονται σε μη δημόσιο schema,
-- ώστε να μην καλούνται από το API, και οι policies εγγραφής ισχύουν μόνο για συνδεδεμένους.
create schema if not exists private;
alter function public.is_super_admin() set schema private;
alter function public.my_union_admin_of(uuid) set schema private;
alter function public.handle_new_user() set schema private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;
revoke execute on function private.is_super_admin() from public, anon;
revoke execute on function private.my_union_admin_of(uuid) from public, anon;
grant execute on function private.is_super_admin() to authenticated;
grant execute on function private.my_union_admin_of(uuid) to authenticated;
alter policy "unions super admin write" on public.unions to authenticated;
alter policy "seasons admin write" on public.seasons to authenticated;
alter policy "clubs admin write" on public.clubs to authenticated;
alter policy "competitions admin write" on public.competitions to authenticated;
alter policy "matches admin write" on public.matches to authenticated;
alter policy "profiles read" on public.profiles to authenticated;
alter policy "profiles super admin update" on public.profiles to authenticated;
