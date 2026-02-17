alter table public.restaurant_submissions
add column if not exists ai_recommendation text,
add column if not exists ai_score smallint,
add column if not exists ai_reason text,
add column if not exists ai_reviewed_at timestamp with time zone,
add column if not exists ai_model text;
