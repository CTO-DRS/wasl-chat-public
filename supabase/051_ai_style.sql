-- 051: AI answer-style instructions, controlled by the app admin.
-- Appended to the built-in Arabic system prompts by the ai edge function.
-- Additive only: new column + one setter RPC; admin_get_ai_settings also returns it.

alter table public.ai_settings
  add column if not exists system_extra text not null default ''
  check (char_length(system_extra) <= 800);

create or replace function public.admin_get_ai_settings()
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare r public.ai_settings%rowtype;
begin
  if not public.is_app_admin() then raise exception 'forbidden'; end if;
  select * into r from public.ai_settings where id limit 1;
  return jsonb_build_object(
    'provider', r.provider,
    'chat_model', r.chat_model,
    'stt_model', r.stt_model,
    'feature_chat', r.feature_chat,
    'feature_translate', r.feature_translate,
    'feature_summarize', r.feature_summarize,
    'feature_transcribe', r.feature_transcribe,
    'feature_moderation', r.feature_moderation,
    'max_input_chars', r.max_input_chars,
    'has_groq_key_override', r.groq_api_key is not null,
    'has_gemini_key_override', r.gemini_api_key is not null,
    'system_extra', r.system_extra,
    'updated_at', r.updated_at
  );
end;
$$;

create or replace function public.admin_set_ai_style(p_text text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not public.is_app_admin() then raise exception 'forbidden'; end if;
  update public.ai_settings set
    system_extra = left(coalesce(trim(p_text), ''), 800),
    updated_by = auth.uid(),
    updated_at = now()
  where id;
end;
$$;

grant execute on function public.admin_get_ai_settings() to authenticated;
grant execute on function public.admin_set_ai_style(text) to authenticated;
