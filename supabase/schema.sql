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
  joined_at timestamptz not null default now()
);
alter table public.profiles enable row level security;
revoke all on public.profiles from anon, authenticated;
grant select on public.profiles to anon, authenticated;
grant update (display_name,bio,area) on public.profiles to authenticated;
drop policy if exists "read public profiles" on public.profiles;
create policy "read public profiles" on public.profiles for select to anon, authenticated using (true);
drop policy if exists "edit own profile" on public.profiles;
create policy "edit own profile" on public.profiles for update to authenticated using (auth.uid()=id) with check (auth.uid()=id);
create or replace function public.create_pawmap_profile() returns trigger
language plpgsql security definer set search_path = '' as $$
declare h text := lower(trim(coalesce(new.raw_user_meta_data->>'username','')));
begin
  if h !~ '^[a-z0-9_]{3,24}$' then raise exception 'Invalid PawMap username'; end if;
  insert into public.profiles(id,username,display_name) values(new.id,h,h);
  return new;
end $$;
revoke all on function public.create_pawmap_profile() from public;
drop trigger if exists pawmap_profile_on_signup on auth.users;
create trigger pawmap_profile_on_signup after insert on auth.users for each row execute function public.create_pawmap_profile();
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
