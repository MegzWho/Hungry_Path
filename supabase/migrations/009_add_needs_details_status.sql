-- Add needs_details status for incomplete submissions

do $$
begin
  if exists (select 1 from pg_type where typname = 'submission_status') then
    alter type public.submission_status add value if not exists 'needs_details';
  end if;
end $$;
