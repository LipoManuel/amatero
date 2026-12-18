-- Διαγραφή προέδρου = διαγραφή της Ένωσης ή του σωματείου του, με όλα τα στοιχεία:
--  * Πρόεδρος Ένωσης: σβήνει η Ένωση, τα μέλη της, οι σεζόν, οι διοργανώσεις, οι αγώνες,
--    τα σωματεία της, και οι λογαριασμοί όσων ανήκουν σε αυτήν (μέλη, σωματεία, διαιτητές).
--  * Πρόεδρος σωματείου: σβήνει το σωματείο και οι αγώνες του.

create or replace function private.delete_scope(target uuid)
returns table (union_ids uuid[], club_ids uuid[], user_ids uuid[])
language sql stable security definer set search_path = ''
as $$
  with u as (
    select coalesce(array_agg(id), '{}') ids from public.unions where president_id = target
  ), c as (
    select coalesce(array_agg(cl.id), '{}') ids from public.clubs cl, u
    where cl.president_id = target or cl.union_id = any(u.ids)
  ), p as (
    select coalesce(array_agg(pr.id), '{}') ids from public.profiles pr, u, c
    where pr.id <> target and pr.role <> 'super_admin'
      and (pr.union_id = any(u.ids) or pr.club_id = any(c.ids))
  )
  select u.ids, c.ids, p.ids from u, c, p;
$$;

-- Τι θα σβηστεί, για να το δείξει η εφαρμογή πριν από την επιβεβαίωση.
create or replace function public.delete_user_preview(target uuid)
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
declare s record;
begin
  if not private.is_super_admin() then
    raise exception 'Μόνο ο Super Admin διαγράφει χρήστες';
  end if;
  select * into s from private.delete_scope(target);
  return jsonb_build_object(
    'unions', (select coalesce(jsonb_agg(name), '[]') from public.unions where id = any(s.union_ids)),
    'clubs', (select coalesce(jsonb_agg(name), '[]') from public.clubs where id = any(s.club_ids)),
    'users', cardinality(s.user_ids),
    'matches', (select count(*) from public.matches m
                where m.home_club_id = any(s.club_ids) or m.away_club_id = any(s.club_ids)
                   or m.competition_id in (select co.id from public.competitions co join public.seasons se on se.id = co.season_id
                                           where se.union_id = any(s.union_ids)))
  );
end;
$$;
revoke execute on function public.delete_user_preview(uuid) from public, anon;
grant execute on function public.delete_user_preview(uuid) to authenticated;

create or replace function public.delete_user(target uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare s record;
begin
  if not private.is_super_admin() then
    raise exception 'Μόνο ο Super Admin διαγράφει χρήστες';
  end if;
  if target = (select auth.uid()) or exists (select 1 from public.profiles p where p.id = target and p.role = 'super_admin') then
    raise exception 'Ο Super Admin δεν διαγράφεται';
  end if;
  if not exists (select 1 from auth.users where id = target) then
    raise exception 'Δεν βρέθηκε ο χρήστης';
  end if;
  select * into s from private.delete_scope(target);

  -- Πρώτα οι λογαριασμοί (και τα προφίλ τους), μετά σωματεία και Ενώσεις.
  delete from auth.users where id = target or id = any(s.user_ids);
  delete from public.matches where home_club_id = any(s.club_ids) or away_club_id = any(s.club_ids);
  delete from public.clubs where id = any(s.club_ids);
  delete from public.unions where id = any(s.union_ids);   -- σεζόν, διοργανώσεις, αγώνες, μέλη
end;
$$;
revoke execute on function public.delete_user(uuid) from public, anon;
grant execute on function public.delete_user(uuid) to authenticated;

revoke execute on function private.delete_scope(uuid) from public, anon, authenticated;
