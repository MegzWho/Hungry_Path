-- Add price level to restaurants and submissions (budget filter support)
alter table if exists public.restaurants
  add column if not exists price_level smallint;

alter table if exists public.restaurant_submissions
  add column if not exists price_level smallint;
