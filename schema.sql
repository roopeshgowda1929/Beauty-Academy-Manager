-- Run once in the Supabase SQL Editor before enabling real use.
-- Each authenticated user gets one isolated workspace. No anonymous data access.
begin;
create table if not exists public.academy_workspaces (
  owner_id uuid primary key references auth.users(id) on delete cascade default auth.uid(),
  revision bigint not null default 0 check (revision >= 0),
  payload jsonb not null check (jsonb_typeof(payload) = 'object' and octet_length(payload::text) <= 8000000),
  updated_at timestamptz not null default now()
);
alter table public.academy_workspaces enable row level security;
revoke all on public.academy_workspaces from public, anon, authenticated;
grant select, insert, update on public.academy_workspaces to authenticated;
drop policy if exists academy_read_own on public.academy_workspaces;
drop policy if exists academy_create_own on public.academy_workspaces;
drop policy if exists academy_update_own on public.academy_workspaces;
create policy academy_read_own on public.academy_workspaces for select to authenticated
  using ((select auth.uid()) = owner_id);
create policy academy_create_own on public.academy_workspaces for insert to authenticated
  with check ((select auth.uid()) = owner_id);
create policy academy_update_own on public.academy_workspaces for update to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);
commit;

-- V2: separate student admissions portal. Safe to rerun on V1.
begin;
create table if not exists public.academy_portals (
  owner_id uuid primary key references auth.users(id) on delete cascade default auth.uid(),
  portal_id uuid unique not null default gen_random_uuid(),
  enabled boolean not null default false,
  academy text not null check (char_length(academy) between 1 and 100),
  course1 text not null check (char_length(course1) between 1 and 100),
  course2 text not null check (char_length(course2) between 1 and 100),
  fee1 numeric(12,2) not null check (fee1 between 0 and 10000000),
  fee2 numeric(12,2) not null check (fee2 between 0 and 10000000),
  advance numeric(12,2) not null check (advance >= 0 and advance <= least(fee1,fee2)),
  upi text not null default '' check (char_length(upi)<=100),
  qr text not null default '' check (char_length(qr)<=700000 and (qr='' or qr ~ '^data:image/(png|jpeg|webp);base64,[A-Za-z0-9+/=]+$'))
);
create table if not exists public.academy_admission_requests (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  portal_id uuid not null references public.academy_portals(portal_id) on delete cascade,
  name text not null,
  phone text not null,
  course text not null,
  fee numeric(12,2) not null,
  advance numeric(12,2) not null,
  preferred_batch text not null default '',
  notes text not null default '',
  photo text not null default '',
  utr text not null default '',
  status text not null default 'Pending' check (status in ('Pending','Approved','Rejected')),
  created_at timestamptz not null default now(),
  decided_at timestamptz
);
create index if not exists academy_request_owner_idx on public.academy_admission_requests(owner_id,created_at desc);
create index if not exists academy_request_rate_idx on public.academy_admission_requests(portal_id,created_at desc);
alter table public.academy_portals enable row level security;
alter table public.academy_admission_requests enable row level security;
revoke all on public.academy_portals, public.academy_admission_requests from public, anon, authenticated;
grant select, insert, update on public.academy_portals to authenticated;
grant select on public.academy_admission_requests to authenticated;
grant update(status,decided_at) on public.academy_admission_requests to authenticated;
drop policy if exists portal_owner on public.academy_portals;
create policy portal_owner on public.academy_portals for all to authenticated
 using ((select auth.uid())=owner_id) with check ((select auth.uid())=owner_id);
drop policy if exists request_owner on public.academy_admission_requests;
create policy request_owner on public.academy_admission_requests for select to authenticated
 using ((select auth.uid())=owner_id);
drop policy if exists request_decision on public.academy_admission_requests;
create policy request_decision on public.academy_admission_requests for update to authenticated
 using ((select auth.uid())=owner_id and status='Pending')
 with check ((select auth.uid())=owner_id and status in ('Approved','Rejected'));

-- These small, explicitly public RPCs disclose only the requested public portal
-- configuration or the status of an unguessable application reference.
create or replace function public.academy_portal_info(p_portal uuid)
returns jsonb language sql stable security definer set search_path='' as $$
  select jsonb_build_object('academy',academy,'course1',course1,'course2',course2,
   'fee1',fee1,'fee2',fee2,'advance',advance,'upi',upi,'qr',qr)
  from public.academy_portals where portal_id=p_portal and enabled;
$$;
create or replace function public.academy_submit_request(
  p_portal uuid, p_name text, p_phone text, p_course integer,
  p_batch text, p_notes text, p_photo text, p_utr text, p_consent boolean
) returns uuid language plpgsql security definer set search_path='' as $$
declare
  cfg public.academy_portals%rowtype;
  request_id uuid;
  phone_clean text;
begin
  select * into cfg from public.academy_portals where portal_id=p_portal and enabled for update;
  if not found then raise exception 'Admissions are closed.'; end if;
  phone_clean := regexp_replace(coalesce(p_phone,''),'[^0-9]','','g');
  if p_consent is distinct from true or p_name is null or char_length(btrim(p_name)) not between 2 and 100
    or char_length(phone_clean) not between 10 and 15
    or p_course is null or p_course not in (1,2)
    or char_length(coalesce(p_batch,''))>100 or char_length(coalesce(p_notes,''))>500
    or char_length(coalesce(p_utr,''))>80 or char_length(coalesce(p_photo,''))>400100
    or (coalesce(p_photo,'')<>'' and p_photo !~ '^data:image/(jpeg|png|webp);base64,[A-Za-z0-9+/=]+$')
  then raise exception 'Check the application fields.'; end if;
  if (select count(*) from public.academy_admission_requests where portal_id=p_portal and created_at>now()-interval '1 hour')>=30
    or (select count(*) from public.academy_admission_requests where portal_id=p_portal and created_at>now()-interval '1 day')>=100
  then raise exception 'Too many requests. Contact the academy or try again later.'; end if;
  if exists(select 1 from public.academy_admission_requests where portal_id=p_portal and phone=phone_clean and created_at>now()-interval '10 minutes')
  then raise exception 'A recent application already exists for this phone. Keep its reference or contact the academy.'; end if;
  insert into public.academy_admission_requests(owner_id,portal_id,name,phone,course,fee,advance,preferred_batch,notes,photo,utr)
  values(cfg.owner_id,p_portal,btrim(p_name),phone_clean,
    case p_course when 1 then cfg.course1 else cfg.course2 end,
    case p_course when 1 then cfg.fee1 else cfg.fee2 end,
    cfg.advance,coalesce(p_batch,''),coalesce(p_notes,''),coalesce(p_photo,''),coalesce(p_utr,''))
  returning id into request_id;
  return request_id;
end;
$$;
create or replace function public.academy_request_status(p_portal uuid,p_request uuid)
returns text language sql stable security definer set search_path='' as $$
  select status from public.academy_admission_requests where portal_id=p_portal and id=p_request;
$$;
-- Approval is one transaction: add a student and mark the request approved.
-- Invoker permissions and ownership checks enforce tenant isolation.
create or replace function public.academy_approve_request(p_request uuid,p_revision bigint,p_student jsonb)
returns bigint language plpgsql security invoker set search_path='' as $$
declare
  req public.academy_admission_requests%rowtype;
  ws public.academy_workspaces%rowtype;
  next_student jsonb;
begin
  if auth.uid() is null then raise exception 'Sign in first.'; end if;
  select * into req from public.academy_admission_requests where id=p_request and owner_id=auth.uid() and status='Pending' for update;
  if not found then raise exception 'Request is no longer pending.'; end if;
  select * into ws from public.academy_workspaces where owner_id=auth.uid() for update;
  if not found or ws.revision<>p_revision then raise exception 'Workspace changed. Sync and reopen the request.'; end if;
  next_student := jsonb_build_object('id',req.id,'name',req.name,'phone',req.phone,
    'course',req.course,'fee',req.fee,'date',coalesce(p_student->>'date',current_date::text),
    'batchId',coalesce(p_student->>'batchId',''),'notes',left(coalesce(p_student->>'notes',''),800),
    'archived',false);
  if exists(select 1 from jsonb_array_elements(ws.payload->'students') as s where s->>'id'=req.id::text)
    then raise exception 'Student already exists.'; end if;
  update public.academy_workspaces set payload=jsonb_set(payload,'{students}',(payload->'students')||jsonb_build_array(next_student)),
   revision=revision+1,updated_at=now() where owner_id=auth.uid();
  update public.academy_admission_requests set status='Approved',decided_at=now() where id=req.id;
  return ws.revision+1;
end;
$$;
revoke execute on function public.academy_portal_info(uuid), public.academy_submit_request(uuid,text,text,integer,text,text,text,text,boolean), public.academy_request_status(uuid,uuid), public.academy_approve_request(uuid,bigint,jsonb) from public,anon,authenticated;
grant execute on function public.academy_portal_info(uuid), public.academy_submit_request(uuid,text,text,integer,text,text,text,text,boolean), public.academy_request_status(uuid,uuid) to anon,authenticated;
grant execute on function public.academy_approve_request(uuid,bigint,jsonb) to authenticated;
commit;
