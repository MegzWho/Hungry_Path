alter table public.restaurant_submissions
add column if not exists google_place_id text;

create index if not exists submissions_google_place_id_idx
on public.restaurant_submissions (google_place_id)
where google_place_id is not null;
