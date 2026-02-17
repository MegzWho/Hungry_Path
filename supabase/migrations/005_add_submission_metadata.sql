-- Add submission metadata for update/report flows
alter table if exists public.restaurant_submissions
  add column if not exists submission_type text not null default 'new';

alter table if exists public.restaurant_submissions
  add column if not exists submitter_notes text;
