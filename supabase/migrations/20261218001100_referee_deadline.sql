alter table public.unions add column if not exists referee_deadline_days int not null default 3
  check (referee_deadline_days between 0 and 30);

create or replace function public.set_referee_deadline(p_union uuid, p_days int)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not (private.is_super_admin() or private.my_union_admin_of(p_union)) then
    raise exception 'Δεν έχεις δικαίωμα.';
  end if;
  if p_days is null or p_days < 0 or p_days > 30 then
    raise exception 'Η προθεσμία πρέπει να είναι από 0 έως 30 ημέρες.';
  end if;
  update public.unions set referee_deadline_days = p_days where id = p_union;
end $$;
revoke execute on function public.set_referee_deadline(uuid, int) from public, anon;
grant execute on function public.set_referee_deadline(uuid, int) to authenticated;
