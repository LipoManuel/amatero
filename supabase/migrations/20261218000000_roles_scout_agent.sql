-- Νέοι ρόλοι: scout (ανιχνευτής ταλέντων) και agent (μάνατζερ / ατζέντης παικτών).
alter type public.app_role add value if not exists 'scout';
alter type public.app_role add value if not exists 'agent';
alter table public.profiles add column if not exists organization text;
alter table public.profiles add column if not exists license_no text;
