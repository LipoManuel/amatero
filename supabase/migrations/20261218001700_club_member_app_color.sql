-- Each member may pick their app colour among the club's kit colours.
alter table public.club_members
  add column if not exists app_color text check (app_color is null or app_color ~ '^[0-9A-F]{6}$');
comment on column public.club_members.app_color is 'The member''s own app colour (main colour RRGGBB) among the club''s kit colours; null = club default.';
