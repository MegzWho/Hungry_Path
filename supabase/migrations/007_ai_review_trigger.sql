---
-- Auto-run AI review on new submissions via pg_net

create extension if not exists pg_net;

create table if not exists public.app_config (
  key text primary key,
  value text not null
);

alter table public.app_config enable row level security;

drop policy if exists "Admins can manage app config" on public.app_config;
create policy "Admins can manage app config"
  on public.app_config
  for all
  using (public.is_admin(auth.uid()));

create or replace function public.get_app_config(config_key text)
returns text
language sql
security definer
set search_path = public
as $$
  select value from public.app_config where key = config_key;
$$;

create or replace function public.ai_review_on_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  function_url text;
  token text;
begin
  function_url := public.get_app_config('ai_review_function_url');
  token := public.get_app_config('ai_review_token');

  if function_url is null or token is null then
    return new;
  end if;

  begin
    perform net.http_post(
      url := function_url,
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'X-Review-Token', token
      ),
      body := jsonb_build_object('submission_id', new.id)
    );
  exception when others then
    -- Ignore HTTP failures to avoid blocking inserts.
    null;
  end;

  return new;
end;
$$;

drop trigger if exists ai_review_submission_insert on public.restaurant_submissions;
create trigger ai_review_submission_insert
after insert on public.restaurant_submissions
for each row execute function public.ai_review_on_insert();
