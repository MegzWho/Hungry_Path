-- Nearby search function (server-side filtering + paging)
create or replace function public.fetch_restaurants_nearby(
  p_lat double precision,
  p_lng double precision,
  p_radius_m integer default 5000,
  p_limit integer default 200,
  p_offset integer default 0,
  p_query text default null,
  p_cuisine text default null
) returns setof public.restaurants
language sql
stable
as $$
  select *
  from public.restaurants
  where is_verified = true
    and is_active = true
    and location is not null
    and ST_DWithin(
      location,
      ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography,
      p_radius_m
    )
    and (
      p_query is null
      or p_query = ''
      or lower(name) like '%' || lower(p_query) || '%'
    )
    and (
      p_cuisine is null
      or p_cuisine = ''
      or p_cuisine = 'All'
      or lower(cuisine) like '%' || lower(p_cuisine) || '%'
    )
  order by ST_Distance(
    location,
    ST_SetSRID(ST_MakePoint(p_lng, p_lat), 4326)::geography
  )
  limit greatest(1, least(p_limit, 200))
  offset greatest(p_offset, 0);
$$;

grant execute on function public.fetch_restaurants_nearby(
  double precision,
  double precision,
  integer,
  integer,
  integer,
  text,
  text
) to anon, authenticated;
