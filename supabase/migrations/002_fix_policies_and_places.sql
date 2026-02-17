-- Fix RLS policy recursion and add Google Places support

create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.user_profiles (id, display_name)
  values (new.id, new.email);
  return new;
end;
$$ language plpgsql security definer;

create or replace function public.is_admin(check_uid uuid)
returns boolean
language sql
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.user_profiles as p
    where p.id = check_uid
      and p.role in ('admin', 'editor')
  );
$$;

alter table public.restaurants
add column if not exists google_place_id text;

create unique index if not exists restaurants_google_place_id_idx
on public.restaurants (google_place_id)
where google_place_id is not null;

drop policy if exists "Profiles readable by owner" on public.user_profiles;
drop policy if exists "Profiles updatable by owner" on public.user_profiles;
drop policy if exists "Profiles manageable by admins" on public.user_profiles;
drop policy if exists "Public can read verified restaurants" on public.restaurants;
drop policy if exists "Admins can manage restaurants" on public.restaurants;
drop policy if exists "Authenticated can submit changes" on public.restaurant_submissions;
drop policy if exists "Users can view their submissions" on public.restaurant_submissions;
drop policy if exists "Admins can manage submissions" on public.restaurant_submissions;

create policy "Profiles readable by owner"
on public.user_profiles for select
using (auth.uid() = id);

create policy "Profiles updatable by owner"
on public.user_profiles for update
using (auth.uid() = id);

create policy "Profiles manageable by admins"
on public.user_profiles for all
using (public.is_admin(auth.uid()));

create policy "Public can read verified restaurants"
on public.restaurants for select
using (is_verified = true and is_active = true);

create policy "Admins can manage restaurants"
on public.restaurants for all
using (public.is_admin(auth.uid()));

create policy "Authenticated can submit changes"
on public.restaurant_submissions for insert
with check (auth.role() = 'authenticated');

create policy "Users can view their submissions"
on public.restaurant_submissions for select
using (submitted_by = auth.uid());

create policy "Admins can manage submissions"
on public.restaurant_submissions for all
using (public.is_admin(auth.uid()));
