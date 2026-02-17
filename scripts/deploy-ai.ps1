param(
  [string]$FunctionName = 'ai-review-submission'
)

supabase functions deploy $FunctionName
