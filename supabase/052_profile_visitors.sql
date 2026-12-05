-- 052: زوّار ملفك (2026-12) — مطفأة افتراضياً ومتبادلة:
-- لا تُسجَّل زيارتك ولا ترى زوّارك إلا إذا فعّلت الميزة، وتُمحى بعد 30 يوماً،
-- ولا يظهر من حظرته أو حظرك. الجدول مغلق على العملاء؛ الوصول عبر دوال فقط.

alter table public.profiles add column if not exists visitors_on boolean not null default false;

create table if not exists public.profile_views (
  viewer uuid not null references auth.users(id) on delete cascade,
  viewed uuid not null references auth.users(id) on delete cascade,
  at timestamptz not null default now(),
  primary key (viewer, viewed),
  check (viewer <> viewed)
);
create index if not exists profile_views_viewed_at on public.profile_views (viewed, at desc);
alter table public.profile_views enable row level security;
revoke all on public.profile_views from anon, authenticated;

create or replace function public.record_profile_view(target uuid)
returns void language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if me is null or target is null or me = target then return; end if;
  -- متبادلة: من أطفأ الميزة لا تُسجَّل زياراته
  if not coalesce((select visitors_on from profiles where id = me), false) then return; end if;
  if exists (select 1 from blocks where (blocker = target and blocked = me) or (blocker = me and blocked = target)) then return; end if;
  insert into profile_views (viewer, viewed, at) values (me, target, now())
    on conflict (viewer, viewed) do update set at = excluded.at;
  delete from profile_views where at < now() - interval '30 days';
end $$;

create or replace function public.my_profile_visitors()
returns table (viewer uuid, display_name text, username text, avatar_url text, at timestamptz)
language sql stable security definer set search_path = public as $$
  select v.viewer, p.display_name, p.username, p.avatar_url, v.at
  from profile_views v
  join profiles p on p.id = v.viewer
  where v.viewed = auth.uid()
    and coalesce((select visitors_on from profiles where id = auth.uid()), false)
    and coalesce(p.visitors_on, false)
    and v.at >= now() - interval '30 days'
    and not exists (select 1 from blocks b where (b.blocker = auth.uid() and b.blocked = v.viewer)
                                         or (b.blocker = v.viewer and b.blocked = auth.uid()))
  order by v.at desc
  limit 100;
$$;

create or replace function public.set_visitors_on(on_ boolean)
returns void language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then return; end if;
  update profiles set visitors_on = on_ where id = auth.uid();
  -- الإطفاء يمحو أثرك: زياراتك المسجّلة وزوّارك
  if not on_ then
    delete from profile_views where viewer = auth.uid() or viewed = auth.uid();
  end if;
end $$;

revoke all on function public.record_profile_view(uuid) from public, anon;
revoke all on function public.my_profile_visitors() from public, anon;
revoke all on function public.set_visitors_on(boolean) from public, anon;
grant execute on function public.record_profile_view(uuid) to authenticated;
grant execute on function public.my_profile_visitors() to authenticated;
grant execute on function public.set_visitors_on(boolean) to authenticated;
