-- Add personalization fields + opening hours support

alter table public.user_profiles
  add column if not exists favorite_cuisines text[] not null default '{}',
  add column if not exists recent_cuisines text[] not null default '{}';

alter table public.restaurants
  add column if not exists opening_hours text;

alter table public.restaurant_submissions
  add column if not exists opening_hours text;
