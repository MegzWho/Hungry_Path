-- Add PostGIS location support + Sta. Maria bounds enforcement
create extension if not exists postgis;

alter table public.restaurants
add column if not exists location geography(Point, 4326);

alter table public.restaurant_submissions
add column if not exists location geography(Point, 4326);

create or replace function public.set_location_from_lat_lng()
returns trigger as $$
begin
  if new.latitude is not null and new.longitude is not null then
    new.location := ST_SetSRID(ST_MakePoint(new.longitude, new.latitude), 4326)::geography;
  else
    new.location := null;
  end if;
  return new;
end;
$$ language plpgsql;

drop trigger if exists restaurants_set_location on public.restaurants;
create trigger restaurants_set_location
before insert or update of latitude, longitude on public.restaurants
for each row execute function public.set_location_from_lat_lng();

drop trigger if exists submissions_set_location on public.restaurant_submissions;
create trigger submissions_set_location
before insert or update of latitude, longitude on public.restaurant_submissions
for each row execute function public.set_location_from_lat_lng();

update public.restaurants
set location = ST_SetSRID(ST_MakePoint(longitude, latitude), 4326)::geography
where location is null and latitude is not null and longitude is not null;

update public.restaurant_submissions
set location = ST_SetSRID(ST_MakePoint(longitude, latitude), 4326)::geography
where location is null and latitude is not null and longitude is not null;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'restaurants_bounds_check'
  ) then
    alter table public.restaurants
    add constraint restaurants_bounds_check
    check (
      latitude >= 14.74 and latitude <= 14.88
      and longitude >= 120.90 and longitude <= 121.02
    ) not valid;
  end if;
end $$;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'submissions_bounds_check'
  ) then
    alter table public.restaurant_submissions
    add constraint submissions_bounds_check
    check (
      (latitude is null or (latitude >= 14.74 and latitude <= 14.88))
      and (longitude is null or (longitude >= 120.90 and longitude <= 121.02))
    ) not valid;
  end if;
end $$;

create index if not exists restaurants_location_gist_idx
on public.restaurants using gist (location);

create index if not exists submissions_location_gist_idx
on public.restaurant_submissions using gist (location);
