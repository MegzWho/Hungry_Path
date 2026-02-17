-- Persist per-user filter preferences for the list view

alter table public.user_profiles
  add column if not exists preferred_distance_meters integer,
  add column if not exists pref_open_now boolean not null default false,
  add column if not exists pref_hidden_only boolean not null default false;
