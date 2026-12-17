-- Run in a NEW Supabase project using the SQL editor.
-- Browser clients use the publishable/anon key; NEVER a service-role key.
create table if not exists public.posts (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade default auth.uid(),
  payload jsonb not null,
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  constraint valid_type check (coalesce(payload->>'type','') in ('rescue','adoption','foster','lost','found','resource','support')),
  constraint required_text check (length(trim(coalesce(payload->>'title',''))) between 1 and 240 and length(trim(coalesce(payload->>'description',''))) between 1 and 3000 and length(trim(coalesce(payload->>'area',''))) between 1 and 240 and length(trim(coalesce(payload->>'reporter',''))) between 1 and 240),
  constraint valid_coords check (jsonb_typeof(payload->'lat')='number' and jsonb_typeof(payload->'lng')='number' and (payload->>'lat')::numeric between -90 and 90 and (payload->>'lng')::numeric between -180 and 180),
  constraint location_privacy check (coalesce(payload->>'visibility','') in ('public','approximate') and ((payload->>'visibility'='public' and payload->>'type'='resource') or (payload->>'visibility'='approximate' and (payload->>'lat')::numeric=round((payload->>'lat')::numeric,2) and (payload->>'lng')::numeric=round((payload->>'lng')::numeric,2)))),
  constraint payload_limit check (octet_length(payload::text) <= 2500000)
);
alter table public.posts add column if not exists is_hidden boolean not null default false;
create index if not exists posts_updated_idx on public.posts(updated_at desc);
create index if not exists posts_owner_idx on public.posts(owner_id);
alter table public.posts enable row level security;
revoke all on public.posts from anon, authenticated;
grant select on public.posts to anon, authenticated;
grant insert (owner_id,payload,updated_at), update (payload,updated_at), delete on public.posts to authenticated;
drop policy if exists "read published posts" on public.posts;
create policy "read published posts" on public.posts for select to anon,authenticated using (true);
drop policy if exists "insert own posts" on public.posts;
create policy "insert own posts" on public.posts for insert to authenticated with check (auth.uid()=owner_id);
drop policy if exists "update own posts" on public.posts;
create policy "update own posts" on public.posts for update to authenticated using (auth.uid()=owner_id) with check (auth.uid()=owner_id);
drop policy if exists "delete own posts" on public.posts;
create policy "delete own posts" on public.posts for delete to authenticated using (auth.uid()=owner_id);
-- Enforce required category-specific fields on the server as well as in React.
create or replace function public.valid_post_details(p jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare
  keys text[];
  k text;
  t text := p->>'type';
  allowed_status text[];
begin
  if t in ('rescue','adoption','foster','lost','found') then
    keys := array['species','count','age','sex','size','colour'];
    if coalesce(p->>'count','') !~ '^[0-9]{1,3}$' then return false; end if;
    if (p->>'count')::integer not between 1 and 100 then return false; end if;
  else keys := array[]::text[]; end if;
  case t
    when 'rescue' then
      keys := keys || array['observedAt','incident','condition','mobile','immediateDanger','stillPresent','needs','reporterAvailability'];
      allowed_status := array['Reported','Acknowledged','Responder assigned','Transport arranged','At vet','Recovering','Resolved','Unable to locate'];
    when 'adoption' then
      keys := keys || array['vaccination','sterilized','dewormed','medical','medicalEvidence','temperament','energy','training','children','dogs','cats','bonded','requirements','screening'];
      allowed_status := array['Available','Screening','Meet scheduled','Trial placement','Adopted','Withdrawn'];
    when 'foster' then
      keys := keys || array['vaccination','sterilized','dewormed','medical','medicalEvidence','startDate','duration','needs','expenses','requirements','isolation'];
      allowed_status := array['Needed','Screening','Matched','In foster care','Completed','Withdrawn'];
    when 'lost' then
      keys := keys || array['identification','lastSeen','collar','microchip','temperament'];
      allowed_status := array['Missing','Sighted','Reunited','Closed'];
    when 'found' then
      keys := keys || array['identification','lastSeen','collar','microchip','condition','inCare','ownershipCheck'];
      allowed_status := array['Found','Owner verification','Reunited','Closed'];
    when 'resource' then
      keys := keys || array['resourceKind','services','supportedSpecies','hours','capacity','coverage','emergency','contact'];
      allowed_status := array['Available','Temporarily unavailable','Closed'];
    when 'support' then
      keys := keys || array['supportKind','beneficiary','quantity','deadline','needs','fulfilled'];
      allowed_status := array['Needed','Partially fulfilled','Fulfilled','Closed'];
    else return false;
  end case;
  foreach k in array keys loop
    if length(trim(coalesce(p->>k,''))) = 0 then return false; end if;
    if k <> 'count' and jsonb_typeof(p->k) <> 'string' then return false; end if;
  end loop;
  if not coalesce(p->>'status'=any(allowed_status),false) then return false; end if;
  if coalesce(p->>'urgency','') not in ('Critical','High','Routine') then return false; end if;
  if jsonb_typeof(p->'updates') is distinct from 'array' then return false; end if;
  if jsonb_typeof(p->'photos') is distinct from 'array' then return false; end if;
  if jsonb_array_length(p->'photos') > 4 then return false; end if;
  if exists(select 1 from jsonb_array_elements_text(p->'photos') a where a not like 'data:image/jpeg;base64,%') then return false; end if;
  if coalesce(p->>'photo','') <> '' and p->>'photo' not like 'data:image/jpeg;base64,%' then return false; end if;
  return true;
end $$;
alter table public.posts drop constraint if exists valid_category_details;
alter table public.posts add constraint valid_category_details check (public.valid_post_details(payload));

-- V4: public pseudonymous profiles. Emails and passwords remain in auth.users.
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null check (username ~ '^[a-z0-9_]{3,24}$'),
  display_name text not null default '' check (char_length(display_name)<=60),
  bio text not null default '' check (char_length(bio)<=300),
  area text not null default '' check (char_length(area)<=80),
  avatar_key text not null default 'paw' check (avatar_key in ('paw','dog','cat','bird','heart')),
  joined_at timestamptz not null default now()
);
alter table public.profiles add column if not exists avatar_key text not null default 'paw' check (avatar_key in ('paw','dog','cat','bird','heart'));
alter table public.profiles add column if not exists is_admin boolean not null default false;
alter table public.profiles add column if not exists is_suspended boolean not null default false;
alter table public.profiles enable row level security;
revoke all on public.profiles from anon, authenticated;
grant select (id,username,display_name,bio,area,avatar_key,joined_at) on public.profiles to anon, authenticated;
grant update (display_name,bio,area,avatar_key) on public.profiles to authenticated;
drop policy if exists "read public profiles" on public.profiles;
create policy "read public profiles" on public.profiles for select to anon, authenticated using (true);
drop policy if exists "edit own profile" on public.profiles;
create policy "edit own profile" on public.profiles for update to authenticated using (auth.uid()=id) with check (auth.uid()=id);
create or replace function public.create_pawmap_profile() returns trigger
language plpgsql security definer set search_path = '' as $$
declare
  h text := lower(trim(coalesce(new.raw_user_meta_data->>'username','')));
  base_handle text;
  suffix text := substring(replace(new.id::text,'-','') from 1 for 8);
begin
  if h !~ '^[a-z0-9_]{3,24}$' then
    base_handle := lower(coalesce(new.raw_user_meta_data->>'preferred_username',split_part(coalesce(new.email,''),'@',1),'member'));
    base_handle := trim(both '_' from regexp_replace(base_handle,'[^a-z0-9_]+','_','g'));
    if length(base_handle)<3 then base_handle := 'member'; end if;
    h := left(base_handle,15)||'_'||suffix;
    while exists(select 1 from public.profiles where username=h) loop
      suffix := substring(replace(gen_random_uuid()::text,'-','') from 1 for 8);
      h := left(base_handle,15)||'_'||suffix;
    end loop;
  end if;
  insert into public.profiles(id,username,display_name)
  values(new.id,h,left(coalesce(nullif(trim(new.raw_user_meta_data->>'full_name'),''),nullif(trim(new.raw_user_meta_data->>'name'),''),h),60));
  return new;
end $$;
revoke all on function public.create_pawmap_profile() from public;
drop trigger if exists pawmap_profile_on_signup on auth.users;
create trigger pawmap_profile_on_signup after insert on auth.users for each row execute function public.create_pawmap_profile();
create or replace function public.pawmap_is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists(select 1 from public.profiles p where p.id=auth.uid() and p.is_admin)
$$;
revoke all on function public.pawmap_is_admin() from public;
grant execute on function public.pawmap_is_admin() to anon,authenticated;

create or replace function public.pawmap_is_suspended() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists(select 1 from public.profiles p where p.id=auth.uid() and p.is_suspended)
$$;
revoke all on function public.pawmap_is_suspended() from public;
grant execute on function public.pawmap_is_suspended() to authenticated;

drop function if exists public.admin_list_profiles();
create function public.admin_list_profiles()
returns table(id uuid,username text,display_name text,area text,joined_at timestamptz,is_admin boolean,is_suspended boolean,post_count bigint)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  return query
    select p.id,p.username,p.display_name,p.area,p.joined_at,p.is_admin,p.is_suspended,count(po.id)::bigint
    from public.profiles p
    left join public.posts po on po.owner_id=p.id
    where not p.is_admin
    group by p.id,p.username,p.display_name,p.area,p.joined_at,p.is_admin,p.is_suspended
    order by p.joined_at desc;
end $$;
revoke all on function public.admin_list_profiles() from public;
grant execute on function public.admin_list_profiles() to authenticated;

create or replace function public.admin_set_user_suspension(p_user_id uuid,p_suspended boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  if exists(select 1 from public.profiles p where p.id=p_user_id and p.is_admin) then
    raise exception 'Admin accounts cannot be suspended here';
  end if;
  update public.profiles set is_suspended=p_suspended where id=p_user_id;
  if not found then raise exception 'Profile not found'; end if;
end $$;
revoke all on function public.admin_set_user_suspension(uuid,boolean) from public;
grant execute on function public.admin_set_user_suspension(uuid,boolean) to authenticated;

create or replace function public.admin_set_post_visibility(p_post_id uuid,p_hidden boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  update public.posts set is_hidden=p_hidden,updated_at=now() where id=p_post_id;
  if not found then raise exception 'Post not found'; end if;
end $$;
revoke all on function public.admin_set_post_visibility(uuid,boolean) from public;
grant execute on function public.admin_set_post_visibility(uuid,boolean) to authenticated;

-- Link each listing to a real profile and enforce the author handle independently of the browser.
-- Fresh project recommended. For existing V3 accounts, backfill profiles before applying this FK.
alter table public.posts drop constraint if exists posts_profile_fk;
alter table public.posts add constraint posts_profile_fk foreign key(owner_id) references public.profiles(id) on delete cascade;
create or replace function public.bind_pawmap_post_author() returns trigger
language plpgsql security definer set search_path = '' as $$
declare h text;
begin
  select username into h from public.profiles where id=new.owner_id;
  if h is null then raise exception 'A profile is required to post'; end if;
  new.payload := jsonb_set(new.payload,'{reporter}',to_jsonb(h),true);
  return new;
end $$;
revoke all on function public.bind_pawmap_post_author() from public;
drop trigger if exists pawmap_bind_author on public.posts;
create trigger pawmap_bind_author before insert or update on public.posts for each row execute function public.bind_pawmap_post_author();

drop policy if exists "read published posts" on public.posts;
drop policy if exists "read visible posts" on public.posts;
create policy "read visible posts" on public.posts for select to anon,authenticated
  using (not is_hidden or owner_id=auth.uid() or public.pawmap_is_admin());
drop policy if exists "insert own posts" on public.posts;
create policy "insert own posts" on public.posts for insert to authenticated
  with check (auth.uid()=owner_id and (not public.pawmap_is_suspended() or public.pawmap_is_admin()));
drop policy if exists "update own posts" on public.posts;
create policy "update own posts" on public.posts for update to authenticated
  using (auth.uid()=owner_id and (not public.pawmap_is_suspended() or public.pawmap_is_admin()))
  with check (auth.uid()=owner_id and (not public.pawmap_is_suspended() or public.pawmap_is_admin()));
drop policy if exists "admin delete posts" on public.posts;
create policy "admin delete posts" on public.posts for delete to authenticated
  using (public.pawmap_is_admin());

-- Community organizations and events. Organization records are exposed through
-- narrow RPCs so private membership and verification state are not public.
create table if not exists public.organizations (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null check (length(trim(name)) between 2 and 120),
  description text not null check (length(trim(description)) between 1 and 1500),
  kind text not null check (kind in ('NGO / shelter','Veterinary clinic','Community feeding group','Volunteer group','Other')),
  website text not null default '' check (length(website)<=240 and (website='' or website ~* '^https?://')),
  area text not null check (length(trim(area)) between 1 and 160),
  verification_status text not null default 'pending' check (verification_status in ('pending','verified','rejected')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.organization_members (
  organization_id uuid not null references public.organizations(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null check (role in ('owner','admin','organizer','volunteer')),
  status text not null default 'active' check (status in ('active','pending','rejected')),
  created_at timestamptz not null default now(),
  primary key (organization_id,user_id)
);
alter table public.organizations enable row level security;
alter table public.organization_members enable row level security;
revoke all on public.organizations,public.organization_members from anon,authenticated;

create or replace function public.pawmap_can_manage_organization(p_org_id text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists(
    select 1
    from public.organizations o
    join public.organization_members m on m.organization_id=o.id
    where o.id::text=p_org_id
      and o.verification_status='verified'
      and m.user_id=auth.uid()
      and m.status='active'
      and m.role in ('owner','admin','organizer')
  )
$$;
revoke all on function public.pawmap_can_manage_organization(text) from public;
grant execute on function public.pawmap_can_manage_organization(text) to authenticated;

create or replace function public.pawmap_organization_verified(p_org_id text) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists(
    select 1 from public.organizations o
    where o.id::text=p_org_id and o.verification_status='verified'
  )
$$;
revoke all on function public.pawmap_organization_verified(text) from public;
grant execute on function public.pawmap_organization_verified(text) to anon,authenticated;

create or replace function public.organization_create(
  p_name text,p_description text,p_kind text,p_website text,p_area text
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare new_id uuid;
begin
  if auth.uid() is null then raise exception 'Sign in to create an organization'; end if;
  if public.pawmap_is_suspended() then raise exception 'Posting access is suspended'; end if;
  insert into public.organizations(owner_id,name,description,kind,website,area)
  values(auth.uid(),trim(p_name),trim(p_description),p_kind,trim(coalesce(p_website,'')),trim(p_area))
  returning id into new_id;
  insert into public.organization_members(organization_id,user_id,role,status)
  values(new_id,auth.uid(),'owner','active');
  return new_id;
end $$;
revoke all on function public.organization_create(text,text,text,text,text) from public;
grant execute on function public.organization_create(text,text,text,text,text) to authenticated;

create or replace function public.organization_directory()
returns table(id uuid,name text,description text,kind text,website text,area text)
language sql stable security definer set search_path = '' as $$
  select o.id,o.name,o.description,o.kind,o.website,o.area
  from public.organizations o
  where o.verification_status='verified'
  order by o.name
$$;
revoke all on function public.organization_directory() from public;
grant execute on function public.organization_directory() to anon,authenticated;

create or replace function public.organization_my_list()
returns table(id uuid,name text,description text,kind text,website text,area text,verification_status text,member_status text,role text)
language sql stable security definer set search_path = '' as $$
  select o.id,o.name,o.description,o.kind,o.website,o.area,o.verification_status,m.status,m.role
  from public.organizations o
  join public.organization_members m on m.organization_id=o.id
  where m.user_id=auth.uid()
  order by o.created_at desc
$$;
revoke all on function public.organization_my_list() from public;
grant execute on function public.organization_my_list() to authenticated;

create or replace function public.admin_list_organizations()
returns table(id uuid,name text,kind text,area text,website text,verification_status text,created_at timestamptz,owner_username text)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  return query
    select o.id,o.name,o.kind,o.area,o.website,o.verification_status,o.created_at,p.username
    from public.organizations o
    join public.profiles p on p.id=o.owner_id
    order by case o.verification_status when 'pending' then 0 when 'verified' then 1 else 2 end,o.created_at desc;
end $$;
revoke all on function public.admin_list_organizations() from public;
grant execute on function public.admin_list_organizations() to authenticated;

create or replace function public.admin_set_organization_verification(p_org_id uuid,p_status text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  if p_status not in ('verified','rejected') then raise exception 'Invalid verification status'; end if;
  update public.organizations set verification_status=p_status,updated_at=now() where id=p_org_id;
  if not found then raise exception 'Organization not found'; end if;
end $$;
revoke all on function public.admin_set_organization_verification(uuid,text) from public;
grant execute on function public.admin_set_organization_verification(uuid,text) to authenticated;

create table if not exists public.event_signups (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  signup_kind text not null check (signup_kind in ('attend','volunteer')),
  status text not null default 'pending' check (status in ('pending','confirmed','declined','cancelled')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(event_id,user_id)
);
alter table public.event_signups enable row level security;
revoke all on public.event_signups from anon,authenticated;

create or replace function public.event_signup(p_event_id uuid,p_signup_kind text) returns void
language plpgsql security definer set search_path = '' as $$
declare event_payload jsonb;
begin
  if auth.uid() is null then raise exception 'Sign in to RSVP'; end if;
  if public.pawmap_is_suspended() then raise exception 'Posting access is suspended'; end if;
  if p_signup_kind not in ('attend','volunteer') then raise exception 'Invalid RSVP type'; end if;
  select payload into event_payload from public.posts where id=p_event_id and not is_hidden for update;
  if event_payload->>'type' is distinct from 'event' then raise exception 'Event not found'; end if;
  if not public.pawmap_organization_verified(event_payload->>'organization_id') then raise exception 'This event organizer is not currently verified'; end if;
  if event_payload->>'status' is distinct from 'Registration open' then raise exception 'This event is not accepting RSVPs'; end if;
  if (event_payload->>'endsAt')::timestamptz < now() then raise exception 'This event has ended'; end if;
  if p_signup_kind='attend'
    and coalesce(event_payload->>'capacity','') ~ '^[0-9]{1,6}$'
    and (select count(*) from public.event_signups s where s.event_id=p_event_id and s.signup_kind='attend' and s.status in ('pending','confirmed') and s.user_id<>auth.uid()) >= (event_payload->>'capacity')::integer
  then raise exception 'This event has reached capacity'; end if;
  insert into public.event_signups(event_id,user_id,signup_kind,status,updated_at)
  values(p_event_id,auth.uid(),p_signup_kind,'pending',now())
  on conflict(event_id,user_id) do update
    set signup_kind=excluded.signup_kind,status='pending',updated_at=now();
end $$;
revoke all on function public.event_signup(uuid,text) from public;
grant execute on function public.event_signup(uuid,text) to authenticated;

create or replace function public.event_my_signups()
returns table(id uuid,event_id uuid,event_title text,signup_kind text,status text,created_at timestamptz)
language sql stable security definer set search_path = '' as $$
  select s.id,s.event_id,p.payload->>'title',s.signup_kind,s.status,s.created_at
  from public.event_signups s
  join public.posts p on p.id=s.event_id
  where s.user_id=auth.uid() and p.payload->>'type'='event'
  order by s.created_at desc
$$;
revoke all on function public.event_my_signups() from public;
grant execute on function public.event_my_signups() to authenticated;

create or replace function public.event_signup_cancel(p_event_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Sign in to manage your RSVP'; end if;
  update public.event_signups set status='cancelled',updated_at=now()
  where event_id=p_event_id and user_id=auth.uid() and status in ('pending','confirmed');
  if not found then raise exception 'Active RSVP not found'; end if;
end $$;
revoke all on function public.event_signup_cancel(uuid) from public;
grant execute on function public.event_signup_cancel(uuid) to authenticated;

create or replace function public.organization_event_signups(p_org_id uuid)
returns table(id uuid,event_id uuid,event_title text,username text,signup_kind text,status text,created_at timestamptz)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.pawmap_can_manage_organization(p_org_id::text) then raise exception 'Verified organization access required'; end if;
  return query
    select s.id,s.event_id,p.payload->>'title',pr.username,s.signup_kind,s.status,s.created_at
    from public.event_signups s
    join public.posts p on p.id=s.event_id
    join public.profiles pr on pr.id=s.user_id
    where p.payload->>'type'='event' and p.payload->>'organization_id'=p_org_id::text
    order by s.created_at desc;
end $$;
revoke all on function public.organization_event_signups(uuid) from public;
grant execute on function public.organization_event_signups(uuid) to authenticated;

create or replace function public.organization_update_event_signup(p_signup_id uuid,p_status text) returns void
language plpgsql security definer set search_path = '' as $$
declare org_id text;
begin
  if p_status not in ('confirmed','declined','cancelled') then raise exception 'Invalid RSVP status'; end if;
  select p.payload->>'organization_id' into org_id
  from public.event_signups s join public.posts p on p.id=s.event_id
  where s.id=p_signup_id and p.payload->>'type'='event';
  if org_id is null or not public.pawmap_can_manage_organization(org_id) then raise exception 'Verified organization access required'; end if;
  update public.event_signups set status=p_status,updated_at=now() where id=p_signup_id;
end $$;
revoke all on function public.organization_update_event_signup(uuid,text) from public;
grant execute on function public.organization_update_event_signup(uuid,text) to authenticated;

-- Reapply post validation and policies after adding the organization helpers.
alter table public.posts drop constraint if exists valid_type;
alter table public.posts add constraint valid_type
  check (coalesce(payload->>'type','') in ('rescue','adoption','foster','lost','found','resource','support','showcase','event'));
create or replace function public.valid_post_details(p jsonb) returns boolean
language plpgsql immutable set search_path = '' as $$
declare
  keys text[];
  k text;
  t text := p->>'type';
  allowed_status text[];
begin
  if t in ('rescue','adoption','foster','lost','found','showcase') then
    keys := array['species','count','age','sex','size','colour'];
    if coalesce(p->>'count','') !~ '^[0-9]{1,3}$' then return false; end if;
    if (p->>'count')::integer not between 1 and 100 then return false; end if;
  else keys := array[]::text[]; end if;
  case t
    when 'rescue' then
      keys := keys || array['observedAt','incident','condition','mobile','immediateDanger','stillPresent','needs','reporterAvailability'];
      allowed_status := array['Reported','Acknowledged','Responder assigned','Transport arranged','At vet','Recovering','Resolved','Unable to locate'];
    when 'adoption' then
      keys := keys || array['vaccination','sterilized','dewormed','medical','medicalEvidence','temperament','energy','training','children','dogs','cats','bonded','requirements','screening'];
      allowed_status := array['Available','Screening','Meet scheduled','Trial placement','Adopted','Withdrawn'];
    when 'foster' then
      keys := keys || array['vaccination','sterilized','dewormed','medical','medicalEvidence','startDate','duration','needs','expenses','requirements','isolation'];
      allowed_status := array['Needed','Screening','Matched','In foster care','Completed','Withdrawn'];
    when 'lost' then
      keys := keys || array['identification','lastSeen','collar','microchip','temperament'];
      allowed_status := array['Missing','Sighted','Reunited','Closed'];
    when 'found' then
      keys := keys || array['identification','lastSeen','collar','microchip','condition','inCare','ownershipCheck'];
      allowed_status := array['Found','Owner verification','Reunited','Closed'];
    when 'resource' then
      keys := keys || array['resourceKind','services','supportedSpecies','hours','capacity','coverage','emergency','contact'];
      allowed_status := array['Available','Temporarily unavailable','Closed'];
    when 'support' then
      keys := keys || array['supportKind','beneficiary','quantity','deadline','needs','fulfilled'];
      allowed_status := array['Needed','Partially fulfilled','Fulfilled','Closed'];
    when 'showcase' then
      keys := keys || array['petBio','temperament','lookingFor'];
      allowed_status := array['Published','Looking for playmates','Archived'];
    when 'event' then
      keys := array['organization_id','eventKind','startsAt','endsAt','venue','organizerName'];
      allowed_status := array['Registration open','Full','Cancelled','Completed'];
    else return false;
  end case;
  foreach k in array keys loop
    if length(trim(coalesce(p->>k,''))) = 0 then return false; end if;
    if k <> 'count' and jsonb_typeof(p->k) <> 'string' then return false; end if;
  end loop;
  if t='support' and p->>'supportKind' not in ('Transport','Food for community animals','Medicine','Foster supplies','Feeding drive volunteers','Shelter supplies','Other') then return false; end if;
  if t='event' and p->>'eventKind' not in ('Pet competition','Vaccination / health camp','Adoption / foster day','Training workshop','Community meetup','Feeding drive','Other') then return false; end if;
  if t='showcase' and p->>'lookingFor' not in ('Just sharing','Playmates','Walking buddies','Pet-friendly recommendations') then return false; end if;
  if t='resource' and p->>'resourceKind' not in ('Veterinary clinic','Emergency animal hospital','Vaccination / sterilisation camp','NGO / shelter','Community feeding group','Animal ambulance','Rehabilitation centre','Volunteer group','Other') then return false; end if;
  if t='event' and coalesce(p->>'organization_id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then return false; end if;
  if t='event' and coalesce(p->>'capacity','') <> '' and coalesce(p->>'capacity','') !~ '^[0-9]{1,6}$' then return false; end if;
  if t='event' then
    begin
      if (p->>'endsAt')::timestamptz <= (p->>'startsAt')::timestamptz then return false; end if;
    exception when invalid_datetime_format or datetime_field_overflow then
      return false;
    end;
  end if;
  if not coalesce(p->>'status'=any(allowed_status),false) then return false; end if;
  if coalesce(p->>'urgency','') not in ('Critical','High','Routine') then return false; end if;
  if jsonb_typeof(p->'updates') is distinct from 'array' then return false; end if;
  if jsonb_typeof(p->'photos') is distinct from 'array' then return false; end if;
  if jsonb_array_length(p->'photos') > 4 then return false; end if;
  if exists(select 1 from jsonb_array_elements_text(p->'photos') a where a not like 'data:image/jpeg;base64,%') then return false; end if;
  if coalesce(p->>'photo','') <> '' and p->>'photo' not like 'data:image/jpeg;base64,%' then return false; end if;
  return true;
end $$;
alter table public.posts drop constraint if exists valid_category_details;
alter table public.posts add constraint valid_category_details check (public.valid_post_details(payload));

drop policy if exists "insert own posts" on public.posts;
create policy "insert own posts" on public.posts for insert to authenticated
  with check (
    auth.uid()=owner_id
    and (not public.pawmap_is_suspended() or public.pawmap_is_admin())
    and (payload->>'type'<>'event' or public.pawmap_can_manage_organization(payload->>'organization_id'))
  );
drop policy if exists "update own posts" on public.posts;
create policy "update own posts" on public.posts for update to authenticated
  using (
    auth.uid()=owner_id
    and (not public.pawmap_is_suspended() or public.pawmap_is_admin())
    and (payload->>'type'<>'event' or public.pawmap_can_manage_organization(payload->>'organization_id'))
  )
  with check (
    auth.uid()=owner_id
    and (not public.pawmap_is_suspended() or public.pawmap_is_admin())
    and (payload->>'type'<>'event' or public.pawmap_can_manage_organization(payload->>'organization_id'))
  );
drop policy if exists "read visible posts" on public.posts;
create policy "read visible posts" on public.posts for select to anon,authenticated
  using (
    (not is_hidden or owner_id=auth.uid() or public.pawmap_is_admin())
    and (
      coalesce(payload->>'type','')<>'event'
      or public.pawmap_organization_verified(payload->>'organization_id')
      or owner_id=auth.uid()
      or public.pawmap_is_admin()
    )
  );
