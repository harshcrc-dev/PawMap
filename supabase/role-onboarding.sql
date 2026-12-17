-- Apply after schema.sql. Sensitive applicant contact details are available
-- only to the applicant and authorized administrators through narrow RPCs.

alter table public.organizations
  add column if not exists contact_name text not null default '',
  add column if not exists contact_email text not null default '',
  add column if not exists contact_phone text not null default '',
  add column if not exists business_address text not null default '',
  add column if not exists postal_code text not null default '',
  add column if not exists registration_ref text not null default '',
  add column if not exists operating_history text not null default '',
  add column if not exists privacy_consent_at timestamptz;

drop function if exists public.organization_create(text,text,text,text,text,text,text,text,text,text,text,text,boolean);
drop function if exists public.organization_create(text,text,text,text,text);
create function public.organization_create(
  p_name text,
  p_description text,
  p_kind text,
  p_website text,
  p_area text,
  p_contact_name text,
  p_contact_email text,
  p_contact_phone text,
  p_business_address text,
  p_postal_code text,
  p_registration_ref text,
  p_operating_history text,
  p_privacy_consent boolean
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare new_id uuid;
begin
  if auth.uid() is null then raise exception 'Sign in to create an organization'; end if;
  if public.pawmap_is_suspended() then raise exception 'Posting access is suspended'; end if;
  if p_kind is null or p_kind not in ('NGO / shelter','Veterinary clinic','Community feeding group','Volunteer group','Other') then
    raise exception 'Choose a valid organization type';
  end if;
  if length(trim(coalesce(p_contact_name,''))) not between 2 and 120 then raise exception 'Enter the contact person name'; end if;
  if length(trim(coalesce(p_contact_email,''))) not between 5 and 254
     or trim(coalesce(p_contact_email,'')) !~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$' then raise exception 'Enter a valid contact email'; end if;
  if trim(coalesce(p_contact_phone,'')) !~ '^\+?[0-9][0-9 ()-]{6,19}$' then raise exception 'Enter a valid contact phone number'; end if;
  if length(trim(coalesce(p_business_address,''))) not between 8 and 500 then raise exception 'Enter the registered or operating address'; end if;
  if trim(coalesce(p_postal_code,'')) !~ '^[0-9]{6}$' then raise exception 'Enter a 6-digit PIN code'; end if;
  if length(trim(coalesce(p_registration_ref,''))) > 160 then raise exception 'Registration details are too long'; end if;
  if length(trim(coalesce(p_operating_history,''))) not between 10 and 1500 then raise exception 'Describe your organization’s work and experience'; end if;
  if p_privacy_consent is distinct from true then raise exception 'Consent is required to review the application'; end if;
  insert into public.organizations(
    owner_id,name,description,kind,website,area,contact_name,contact_email,contact_phone,
    business_address,postal_code,registration_ref,operating_history,privacy_consent_at
  )
  values(
    auth.uid(),trim(p_name),trim(p_description),p_kind,trim(coalesce(p_website,'')),trim(p_area),
    trim(p_contact_name),lower(trim(p_contact_email)),trim(p_contact_phone),trim(p_business_address),
    trim(p_postal_code),trim(coalesce(p_registration_ref,'')),trim(p_operating_history),now()
  )
  returning id into new_id;
  insert into public.organization_members(organization_id,user_id,role,status)
  values(new_id,auth.uid(),'owner','active');
  return new_id;
end $$;
revoke all on function public.organization_create(text,text,text,text,text,text,text,text,text,text,text,text,boolean) from public;
grant execute on function public.organization_create(text,text,text,text,text,text,text,text,text,text,text,text,boolean) to authenticated;

drop function if exists public.admin_list_organizations();
create function public.admin_list_organizations()
returns table(
  id uuid,name text,description text,kind text,area text,website text,verification_status text,
  created_at timestamptz,owner_username text,contact_name text,contact_email text,
  contact_phone text,business_address text,postal_code text,registration_ref text,
  operating_history text
)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  return query
    select o.id,o.name,o.description,o.kind,o.area,o.website,o.verification_status,o.created_at,p.username,
      o.contact_name,o.contact_email,o.contact_phone,o.business_address,o.postal_code,
      o.registration_ref,o.operating_history
    from public.organizations o
    join public.profiles p on p.id=o.owner_id
    order by case o.verification_status when 'pending' then 0 when 'verified' then 1 else 2 end,o.created_at desc;
end $$;
revoke all on function public.admin_list_organizations() from public;
grant execute on function public.admin_list_organizations() to authenticated;

create table if not exists public.role_applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null check (role in ('event_host','foster','adopter','seller')),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  full_name text not null,
  email text not null,
  phone text not null,
  home_address text not null,
  area text not null,
  postal_code text not null,
  experience text not null,
  details jsonb not null default '{}'::jsonb check (
    jsonb_typeof(details)='object' and octet_length(details::text)<=20000
  ),
  reviewer_notes text not null default '',
  consent_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique(user_id,role)
);
alter table public.role_applications enable row level security;
revoke all on public.role_applications from anon,authenticated;

create or replace function public.role_application_submit(
  p_role text,p_full_name text,p_email text,p_phone text,p_home_address text,
  p_area text,p_postal_code text,p_experience text,p_details jsonb,p_privacy_consent boolean
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare new_id uuid; required_keys text[]; key_name text;
begin
  if auth.uid() is null then raise exception 'Sign in to submit an application'; end if;
  if public.pawmap_is_suspended() then raise exception 'Posting access is suspended'; end if;
  if p_role is null or p_role not in ('event_host','foster','adopter','seller') then raise exception 'Choose a valid role'; end if;
  if length(trim(coalesce(p_full_name,''))) not between 2 and 120 then raise exception 'Enter your full legal name'; end if;
  if length(trim(coalesce(p_email,''))) not between 5 and 254
     or trim(coalesce(p_email,'')) !~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$' then raise exception 'Enter a valid email address'; end if;
  if trim(coalesce(p_phone,'')) !~ '^\+?[0-9][0-9 ()-]{6,19}$' then raise exception 'Enter a valid phone number'; end if;
  if length(trim(coalesce(p_home_address,''))) not between 8 and 500 then raise exception 'Enter your full residential or business address'; end if;
  if length(trim(coalesce(p_area,''))) not between 2 and 160 then raise exception 'Enter your locality or service area'; end if;
  if trim(coalesce(p_postal_code,'')) !~ '^[0-9]{6}$' then raise exception 'Enter a 6-digit PIN code'; end if;
  if length(trim(coalesce(p_experience,''))) not between 10 and 1500 then raise exception 'Describe your relevant experience'; end if;
  if p_privacy_consent is distinct from true then raise exception 'Consent is required to review the application'; end if;
  if jsonb_typeof(p_details) is distinct from 'object' or octet_length(p_details::text)>20000 then raise exception 'Invalid application details'; end if;
  if exists(
    select 1 from jsonb_each(p_details) detail
    where jsonb_typeof(detail.value) is distinct from 'string'
      or length(detail.value #>> '{}')>2000
  ) then raise exception 'Role-specific answers must be plain text under 2,000 characters'; end if;
  required_keys := case p_role
    when 'event_host' then array['organization_id','event_kind','proposed_date','event_plan','venue','capacity','safety_plan']
    when 'foster' then array['housing_type','household_consent','landlord_permission','other_pets','availability','emergency_plan']
    when 'adopter' then array['living_arrangement','household_consent','other_pets','care_plan','vet_plan']
    when 'seller' then array['business_name','categories','licenses','return_policy','no_live_animals']
  end;
  foreach key_name in array required_keys loop
    if length(trim(coalesce(p_details->>key_name,''))) not between 1 and 2000 then
      raise exception 'Complete all required role-specific questions';
    end if;
  end loop;
  if p_role='event_host' then
    if coalesce(p_details->>'organization_id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       or not public.pawmap_organization_verified(p_details->>'organization_id') then
      raise exception 'Choose a currently verified organization to host with';
    end if;
    if p_details->>'event_kind' not in ('Competition','Health camp','Adoption / foster day','Workshop','Community meetup','Feeding drive','Other')
       or coalesce(p_details->>'capacity','') !~ '^[1-9][0-9]{0,5}$' then
      raise exception 'Enter a valid event type and expected attendance';
    end if;
    begin
      if (p_details->>'proposed_date')::date < current_date then raise exception 'The proposed event date must be today or later'; end if;
    exception when invalid_datetime_format or datetime_field_overflow then
      raise exception 'Enter a valid proposed event date';
    end;
  elsif p_role='foster' then
    if p_details->>'housing_type' not in ('Owned','Rented','Family home','Other')
       or p_details->>'household_consent' is distinct from 'Yes'
       or p_details->>'landlord_permission' not in ('Not applicable','Confirmed','Not yet confirmed') then
      raise exception 'Confirm household agreement and provide valid housing details';
    end if;
  elsif p_role='adopter' then
    if p_details->>'living_arrangement' not in ('Owned home','Rented home','Family home','Other')
       or p_details->>'household_consent' is distinct from 'Yes' then
      raise exception 'Confirm household agreement and provide valid living arrangements';
    end if;
  end if;
  if p_role='seller' and p_details->>'no_live_animals' is distinct from 'yes' then
    raise exception 'PawMap seller applications currently cover pet products and services, not live animal sales';
  end if;
  if p_role='seller' and length(trim(coalesce(p_details->>'website',''))) > 0
     and p_details->>'website' !~* '^https?://' then raise exception 'Enter a valid public business website'; end if;
  insert into public.role_applications as current_application(
    user_id,role,status,full_name,email,phone,home_address,area,postal_code,experience,details,reviewer_notes,updated_at
  )
  values(
    auth.uid(),p_role,'pending',trim(p_full_name),lower(trim(p_email)),trim(p_phone),
    trim(p_home_address),trim(p_area),trim(p_postal_code),trim(p_experience),p_details,'',now()
  )
  on conflict(user_id,role) do update set
    status='pending',full_name=excluded.full_name,email=excluded.email,phone=excluded.phone,
    home_address=excluded.home_address,area=excluded.area,postal_code=excluded.postal_code,
    experience=excluded.experience,details=excluded.details,reviewer_notes='',updated_at=now()
  where current_application.status <> 'approved'
  returning id into new_id;
  if new_id is null then raise exception 'This role is already approved for your account'; end if;
  return new_id;
end $$;
revoke all on function public.role_application_submit(text,text,text,text,text,text,text,text,jsonb,boolean) from public;
grant execute on function public.role_application_submit(text,text,text,text,text,text,text,text,jsonb,boolean) to authenticated;

create or replace function public.role_application_my_list()
returns table(
  id uuid,role text,status text,full_name text,email text,phone text,home_address text,
  area text,postal_code text,experience text,details jsonb,reviewer_notes text,
  created_at timestamptz,updated_at timestamptz
)
language sql stable security definer set search_path = '' as $$
  select a.id,a.role,a.status,a.full_name,a.email,a.phone,a.home_address,a.area,
    a.postal_code,a.experience,a.details,a.reviewer_notes,a.created_at,a.updated_at
  from public.role_applications a
  where a.user_id=auth.uid()
  order by a.updated_at desc
$$;
revoke all on function public.role_application_my_list() from public;
grant execute on function public.role_application_my_list() to authenticated;

create or replace function public.admin_role_application_list()
returns table(
  id uuid,user_id uuid,username text,role text,status text,full_name text,email text,
  phone text,home_address text,area text,postal_code text,experience text,
  details jsonb,reviewer_notes text,created_at timestamptz
)
language plpgsql stable security definer set search_path = '' as $$
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  return query
    select a.id,a.user_id,p.username,a.role,a.status,a.full_name,a.email,a.phone,
      a.home_address,a.area,a.postal_code,a.experience,a.details,a.reviewer_notes,a.created_at
    from public.role_applications a
    join public.profiles p on p.id=a.user_id
    order by case a.status when 'pending' then 0 when 'approved' then 1 else 2 end,a.created_at desc;
end $$;
revoke all on function public.admin_role_application_list() from public;
grant execute on function public.admin_role_application_list() to authenticated;

create or replace function public.admin_role_application_review(p_application_id uuid,p_status text,p_notes text)
returns void
language plpgsql security definer set search_path = '' as $$
declare app public.role_applications%rowtype; organization_id uuid;
begin
  if not public.pawmap_is_admin() then raise exception 'Admin access required'; end if;
  if p_status is null or p_status not in ('approved','rejected') then raise exception 'Choose approved or rejected'; end if;
  if length(coalesce(p_notes,''))>1000 then raise exception 'Review notes are too long'; end if;
  select * into app from public.role_applications where id=p_application_id for update;
  if not found then raise exception 'Application not found'; end if;
  if app.status<>'pending' and app.status<>p_status then raise exception 'A reviewed application cannot be reclassified'; end if;
  if app.role='event_host' and p_status='approved' then
    begin
      organization_id := (app.details->>'organization_id')::uuid;
    exception when invalid_text_representation then
      raise exception 'The selected organization is invalid';
    end;
    if not public.pawmap_organization_verified(organization_id::text) then
      raise exception 'The linked organization must be verified before approving event hosting';
    end if;
    insert into public.organization_members as current_member(organization_id,user_id,role,status)
    values(organization_id,app.user_id,'organizer','active')
    on conflict(organization_id,user_id) do update set
      role=case when current_member.role='owner' then 'owner' else 'organizer' end,
      status='active';
  end if;
  update public.role_applications
  set status=p_status,reviewer_notes=trim(coalesce(p_notes,'')),updated_at=now()
  where id=p_application_id;
end $$;
revoke all on function public.admin_role_application_review(uuid,text,text) from public;
grant execute on function public.admin_role_application_review(uuid,text,text) to authenticated;

create or replace function public.profile_update(p_username text,p_display_name text,p_bio text,p_area text,p_avatar_key text)
returns void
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
    set username=next_username,display_name=trim(coalesce(p_display_name,'')),
      bio=trim(coalesce(p_bio,'')),area=trim(coalesce(p_area,'')),avatar_key=p_avatar_key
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

notify pgrst,'reload schema';
