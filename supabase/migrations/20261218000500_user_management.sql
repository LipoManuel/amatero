-- Κανόνες διαχείρισης χρηστών:
--  * Αιτήσεις (pending): ο Super Admin εγκρίνει μόνο Ενώσεις, Scouts και Μάνατζερ.
--    Σωματεία και διαιτητές τα εγκρίνει μόνο η Ένωσή τους.
--  * Εγκεκριμένοι χρήστες: ενεργοποίηση / απενεργοποίηση (approved <-> disabled)
--    από τον Super Admin, ή από την Ένωση για τα δικά της σωματεία και διαιτητές.
--  * Ο απενεργοποιημένος χρήστης δεν μπορεί να συνδεθεί (banned_until).
--  * Διαγραφή χρήστη: μόνο ο Super Admin.

create or replace function public.set_profile_status(target uuid, new_status public.account_status)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  t public.profiles;
  req public.union_requests;
  creq public.club_requests;
  new_union uuid;
  new_club uuid;
  union_owned boolean;
  my_union boolean;
begin
  select * into t from public.profiles where id = target;
  if not found then
    raise exception 'Δεν βρέθηκε ο χρήστης';
  end if;
  if t.role = 'super_admin' then
    raise exception 'Ο Super Admin δεν αλλάζει από εδώ';
  end if;

  union_owned := t.role in ('club_admin', 'referee');
  my_union := union_owned and t.union_id is not null and private.my_union_admin_of(t.union_id);

  if t.status in ('pending', 'rejected') then
    -- Απόφαση πάνω σε αίτηση
    if new_status not in ('approved', 'rejected') then
      raise exception 'Η αίτηση μπορεί μόνο να εγκριθεί ή να απορριφθεί';
    end if;
    if union_owned and not my_union then
      raise exception 'Αυτή την αίτηση την εγκρίνει η Ένωση';
    end if;
    if not union_owned and not private.is_super_admin() then
      raise exception 'Δεν έχεις δικαίωμα να εγκρίνεις αυτή την αίτηση';
    end if;
  else
    -- Εγκεκριμένος ή απενεργοποιημένος χρήστης
    if new_status not in ('approved', 'disabled') then
      raise exception 'Ένας εγκεκριμένος χρήστης μπορεί μόνο να ενεργοποιηθεί ή να απενεργοποιηθεί';
    end if;
    if not (private.is_super_admin() or my_union) then
      raise exception 'Δεν έχεις δικαίωμα να αλλάξεις αυτόν τον χρήστη';
    end if;
    update public.profiles set status = new_status where id = target;
    update auth.users
      set banned_until = case when new_status = 'disabled' then 'infinity'::timestamptz else null end
      where id = target;
    return;
  end if;

  select * into req from public.union_requests where profile_id = target;
  select * into creq from public.club_requests where profile_id = target;

  if t.role = 'eps_admin' and req.id is not null and req.union_id is null and new_status = 'approved' then
    if exists (select 1 from public.unions u where lower(u.name) = lower(req.union_name)) then
      raise exception 'Υπάρχει ήδη Ένωση με το όνομα %', req.union_name;
    end if;
    insert into public.unions (name, slug, region, city, address, email, phone, president_id)
    values (req.union_name, 'u-' || left(replace(gen_random_uuid()::text, '-', ''), 10), req.region, req.city,
            req.address, req.union_email, req.union_phone, target)
    returning id into new_union;
    update public.union_requests set status = 'approved', union_id = new_union where id = req.id;
    update public.profiles set status = 'approved', union_id = new_union where id = target;
    insert into public.union_members (union_id, full_name, title, email, phone, can_manage, profile_id)
    values (new_union, coalesce(t.full_name, t.email), 'Πρόεδρος', t.email, t.phone, true, target);
  elsif t.role = 'club_admin' and creq.id is not null and creq.club_id is null and new_status = 'approved' then
    if exists (select 1 from public.clubs c where c.union_id = creq.union_id and lower(c.name) = lower(creq.club_name)) then
      raise exception 'Υπάρχει ήδη σωματείο με το όνομα % σε αυτή την Ένωση', creq.club_name;
    end if;
    insert into public.clubs (union_id, name, city, founded_year, colors, home_ground, email, phone, president_id)
    values (creq.union_id, creq.club_name, creq.city, creq.founded_year, creq.colors, creq.home_ground,
            creq.club_email, creq.club_phone, target)
    returning id into new_club;
    update public.club_requests set status = 'approved', club_id = new_club where id = creq.id;
    update public.profiles set status = 'approved', club_id = new_club where id = target;
  else
    if req.id is not null and req.union_id is null then
      update public.union_requests set status = new_status where id = req.id;
    end if;
    if creq.id is not null and creq.club_id is null then
      update public.club_requests set status = new_status where id = creq.id;
    end if;
    update public.profiles set status = new_status where id = target;
  end if;
end;
$$;
revoke execute on function public.set_profile_status(uuid, public.account_status) from public, anon;
grant execute on function public.set_profile_status(uuid, public.account_status) to authenticated;

-- Διαγραφή χρήστη (λογαριασμός σύνδεσης και προφίλ). Οι Ενώσεις και τα σωματεία
-- που έχουν ήδη δημιουργηθεί μένουν, απλώς χωρίς πρόεδρο.
create or replace function public.delete_user(target uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not private.is_super_admin() then
    raise exception 'Μόνο ο Super Admin διαγράφει χρήστες';
  end if;
  if target = (select auth.uid()) or exists (select 1 from public.profiles p where p.id = target and p.role = 'super_admin') then
    raise exception 'Ο Super Admin δεν διαγράφεται';
  end if;
  delete from auth.users where id = target;
  if not found then
    raise exception 'Δεν βρέθηκε ο χρήστης';
  end if;
end;
$$;
revoke execute on function public.delete_user(uuid) from public, anon;
grant execute on function public.delete_user(uuid) to authenticated;
