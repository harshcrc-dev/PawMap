-- Apply once to an existing PawMap database before deploying avatar editing.
alter table public.profiles
  add column if not exists avatar_key text not null default 'paw'
  check (avatar_key in ('paw','dog','cat','bird','heart'));

grant select (id,username,display_name,bio,area,avatar_key,joined_at)
  on public.profiles to anon, authenticated;
grant update (display_name,bio,area,avatar_key)
  on public.profiles to authenticated;

create or replace function public.profile_update(
  p_username text,
  p_display_name text,
  p_bio text,
  p_area text,
  p_avatar_key text
) returns void
language plpgsql security definer set search_path = '' as $$
declare next_username text;
begin
  if auth.uid() is null then raise exception 'Sign in to update your profile'; end if;
  next_username := lower(trim(coalesce(p_username,'')));
  if next_username !~ '^[a-z0-9_]{3,24}$' then
    raise exception 'Username must be 3–24 lowercase letters, numbers, or underscores';
  end if;
  if length(trim(coalesce(p_display_name,'')))>60
     or length(trim(coalesce(p_bio,'')))>300
     or length(trim(coalesce(p_area,'')))>80 then
    raise exception 'Profile details exceed the allowed length';
  end if;
  if coalesce(p_avatar_key,'') not in ('paw','dog','cat','bird','heart') then
    raise exception 'Choose a supported profile avatar';
  end if;
  begin
    update public.profiles
    set username=next_username,
      display_name=trim(coalesce(p_display_name,'')),
      bio=trim(coalesce(p_bio,'')),
      area=trim(coalesce(p_area,'')),
      avatar_key=p_avatar_key
    where id=auth.uid();
  exception when unique_violation then
    raise exception 'That username is already taken. Choose another.';
  end;
  if not found then raise exception 'Profile not found'; end if;
  update public.posts
  set payload=jsonb_set(payload,'{reporter}',to_jsonb(next_username),true)
  where owner_id=auth.uid();
end $$;

revoke all on function public.profile_update(text,text,text,text,text) from public;
grant execute on function public.profile_update(text,text,text,text,text) to authenticated;

create table if not exists public.profile_badges (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  awarded_by uuid not null references public.profiles(id),
  badge_key text not null check (badge_key in ('community_helper','animal_advocate','rescue_partner','event_host','showcase_creator')),
  admin_note text not null default '' check (char_length(admin_note)<=240),
  awarded_at timestamptz not null default now(),
  unique(user_id,badge_key)
);
alter table public.profile_badges enable row level security;
revoke all on public.profile_badges from anon,authenticated;

create table if not exists public.post_awards (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  award_key text not null check (award_key in ('helpful','heartwarming','community_care')),
  created_at timestamptz not null default now(),
  primary key(post_id,user_id)
);
alter table public.post_awards enable row level security;
revoke all on public.post_awards from anon,authenticated;

create or replace function public.profile_public_badges(p_user_id uuid)
returns table(id uuid,badge_key text,awarded_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select b.id,b.badge_key,b.awarded_at
  from public.profile_badges b
  where b.user_id=p_user_id
  order by b.awarded_at desc
$$;
revoke all on function public.profile_public_badges(uuid) from public;
grant execute on function public.profile_public_badges(uuid) to anon,authenticated;

create or replace function public.admin_award_profile_badge(p_user_id uuid,p_badge_key text,p_note text default '')
returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  if p_badge_key not in ('community_helper','animal_advocate','rescue_partner','event_host','showcase_creator') then
    raise exception 'Choose a supported profile badge';
  end if;
  if length(trim(coalesce(p_note,'')))>240 then raise exception 'Admin notes must be 240 characters or fewer'; end if;
  if p_user_id=auth.uid() then raise exception 'Admins cannot award badges to themselves'; end if;
  if not exists(select 1 from public.profiles p where p.id=p_user_id) then raise exception 'Profile not found'; end if;
  insert into public.profile_badges(user_id,awarded_by,badge_key,admin_note,awarded_at)
  values(p_user_id,auth.uid(),p_badge_key,trim(coalesce(p_note,'')),now())
  on conflict(user_id,badge_key) do update
    set awarded_by=excluded.awarded_by,admin_note=excluded.admin_note,awarded_at=excluded.awarded_at;
end $$;
revoke all on function public.admin_award_profile_badge(uuid,text,text) from public;
grant execute on function public.admin_award_profile_badge(uuid,text,text) to authenticated;

create or replace function public.admin_list_profile_badges()
returns table(id uuid,user_id uuid,username text,badge_key text,awarded_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  return query
    select b.id,b.user_id,p.username,b.badge_key,b.awarded_at
    from public.profile_badges b
    join public.profiles p on p.id=b.user_id
    order by b.awarded_at desc;
end $$;
revoke all on function public.admin_list_profile_badges() from public;
grant execute on function public.admin_list_profile_badges() to authenticated;

create or replace function public.admin_revoke_profile_badge(p_badge_id uuid)
returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  delete from public.profile_badges where id=p_badge_id;
  if not found then raise exception 'Profile badge not found'; end if;
end $$;
revoke all on function public.admin_revoke_profile_badge(uuid) from public;
grant execute on function public.admin_revoke_profile_badge(uuid) to authenticated;

create or replace function public.post_award_give(p_post_id uuid,p_award_key text)
returns void
language plpgsql security definer set search_path = '' as $$
declare post_owner uuid; post_hidden boolean;
begin
  if auth.uid() is null then raise exception 'Sign in to award a post'; end if;
  if public.pawmap_is_suspended() then raise exception 'Posting access is suspended'; end if;
  if p_award_key not in ('helpful','heartwarming','community_care') then raise exception 'Choose a supported post award'; end if;
  select p.owner_id,p.is_hidden into post_owner,post_hidden from public.posts p where p.id=p_post_id;
  if not found or post_hidden then raise exception 'Post not found'; end if;
  if post_owner=auth.uid() then raise exception 'You cannot award your own post'; end if;
  insert into public.post_awards(post_id,user_id,award_key)
  values(p_post_id,auth.uid(),p_award_key)
  on conflict(post_id,user_id) do update
    set award_key=excluded.award_key,created_at=now();
end $$;
revoke all on function public.post_award_give(uuid,text) from public;
grant execute on function public.post_award_give(uuid,text) to authenticated;

create or replace function public.post_award_summary(p_post_id uuid)
returns table(award_key text,award_count bigint,awarded_by_me boolean)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not exists(select 1 from public.posts p where p.id=p_post_id and not p.is_hidden) then
    raise exception 'Post not found';
  end if;
  return query
    select options.key,count(a.user_id)::bigint,
      coalesce(bool_or(a.user_id=auth.uid()),false)
    from (values('helpful'::text),('heartwarming'::text),('community_care'::text)) options(key)
    left join public.post_awards a on a.post_id=p_post_id and a.award_key=options.key
    group by options.key
    order by options.key;
end $$;
revoke all on function public.post_award_summary(uuid) from public;
grant execute on function public.post_award_summary(uuid) to anon,authenticated;

create or replace function public.community_leaderboard(p_limit integer default 10)
returns table(user_id uuid,username text,display_name text,avatar_key text,award_count bigint)
language sql stable security definer set search_path = '' as $$
  select p.id,p.username,p.display_name,p.avatar_key,count(*)::bigint
  from public.post_awards a
  join public.posts post on post.id=a.post_id and not post.is_hidden
  join public.profiles p on p.id=post.owner_id
  where p.id<>a.user_id
  group by p.id,p.username,p.display_name,p.avatar_key,p.joined_at
  order by count(*) desc,p.joined_at,p.username
  limit greatest(1,least(coalesce(p_limit,10),50))
$$;
revoke all on function public.community_leaderboard(integer) from public;
grant execute on function public.community_leaderboard(integer) to anon,authenticated;

notify pgrst,'reload schema';
