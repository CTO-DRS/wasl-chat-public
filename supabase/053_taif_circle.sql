-- وصل شات (2026-12): «طيف» — دائرة المقرّبين — ترحيل 053
-- شغّله بعد 052_profile_visitors.sql
--
-- الطيف (اسم وصل للحالات) يمكن أن يُنشر للمقرّبين فقط: العميل يغلّف مفتاحه
-- لهم وحدهم. هذا الترحيل يجعل التغذية تُظهر الطيف لمن يملك ظرفاً فقط، فمن هو
-- خارج الدائرة لا يرى صفاً مشفّراً ولا يعرف بوجوده. نفس التوقيع والأعمدة.

create or replace function public.my_status_feed()
returns table (
  status_id uuid,
  author_id uuid,
  author_name text,
  author_avatar text,
  kind text,
  body text,
  media_path text,
  media_mime text,
  reply_to uuid,
  created_at timestamptz,
  expires_at timestamptz,
  wrapped_key text,
  viewed boolean,
  views_count int
) language sql security definer stable set search_path = public as $$
  with dmp as (
    select distinct o.user_id as uid
    from conversation_participants me
    join conversations c on c.id = me.conversation_id and c.is_group = false
    join conversation_participants o
      on o.conversation_id = me.conversation_id and o.user_id <> me.user_id
    where me.user_id = auth.uid()
  ),
  allowed as (
    select uid from dmp
    union select auth.uid()
  )
  select
    s.id,
    s.user_id,
    coalesce(p.display_name, p.username, 'مستخدم'),
    p.avatar_url,
    s.kind,
    s.body,
    s.media_path,
    s.media_mime,
    s.reply_to,
    s.created_at,
    s.expires_at,
    (select e.wrapped_key from status_key_envelopes e
      where e.status_id = s.id and e.viewer_id = auth.uid()),
    exists (select 1 from status_views v
      where v.status_id = s.id and v.viewer_id = auth.uid()),
    (select count(*)::int from status_views v where v.status_id = s.id)
  from statuses s
  join profiles p on p.id = s.user_id
  where s.user_id in (select uid from allowed)
    and s.expires_at > now()
    -- «طيف»: من لا ظرف له لا يرى أن هناك طيفاً أصلاً (دائرة المقرّبين)
    and (s.user_id = auth.uid() or exists (select 1 from status_key_envelopes e
        where e.status_id = s.id and e.viewer_id = auth.uid()))
    and not exists (select 1 from blocks b
        where (b.blocker = auth.uid() and b.blocked = s.user_id)
           or (b.blocker = s.user_id and b.blocked = auth.uid()))
  order by s.created_at desc
$$;

revoke execute on function public.my_status_feed() from public, anon;
grant execute on function public.my_status_feed() to authenticated;
