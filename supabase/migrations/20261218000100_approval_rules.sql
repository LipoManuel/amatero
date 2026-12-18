-- Ποιος εγκρίνει ποιον:
--   Super Admin: Ενώσεις (eps_admin), scouts, μάνατζερ (και όλους τους υπόλοιπους αν χρειαστεί)
--   Διαχειριστής Ένωσης: σωματεία (club_admin) και διαιτητές της Ένωσής του

create or replace function private.handle_new_user()
returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  requested text := coalesce(meta ->> 'account_type', 'club_admin');
  is_owner boolean;
begin
  select exists (select 1 from public.super_admin_emails s where lower(s.email) = lower(new.email)) into is_owner;
  if requested not in ('eps_admin', 'club_admin', 'referee', 'scout', 'agent') then
    requested := 'club_admin';
  end if;
  insert into public.profiles (id, email, full_name, phone, position, organization, license_no, role, status, union_id)
  values (
    new.id,
    new.email,
    meta ->> 'full_name',
    meta ->> 'phone',
    meta ->> 'position',
    nullif(meta ->> 'organization', ''),
    nullif(meta ->> 'license_no', ''),
    case when is_owner then 'super_admin'::public.app_role else requested::public.app_role end,
    case when is_owner then 'approved'::public.account_status else 'pending'::public.account_status end,
    case when requested in ('scout', 'agent') or is_owner then null else nullif(meta ->> 'union_id', '')::uuid end
  );
  return new;
end;
$$;

-- Αλλαγή κατάστασης αίτησης, με έλεγχο δικαιωμάτων ανά ρόλο.
create or replace function public.set_profile_status(target uuid, new_status public.account_status)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  t public.profiles;
begin
  select * into t from public.profiles where id = target;
  if not found then
    raise exception 'Δεν βρέθηκε ο χρήστης';
  end if;
  if t.role = 'super_admin' then
    raise exception 'Ο Super Admin δεν αλλάζει από εδώ';
  end if;
  if private.is_super_admin()
     or (t.role in ('club_admin', 'referee') and t.union_id is not null and private.my_union_admin_of(t.union_id)) then
    update public.profiles set status = new_status where id = target;
  else
    raise exception 'Δεν έχεις δικαίωμα να εγκρίνεις αυτή την αίτηση';
  end if;
end;
$$;
revoke execute on function public.set_profile_status(uuid, public.account_status) from public, anon;
grant execute on function public.set_profile_status(uuid, public.account_status) to authenticated;
