-- Research Agent initial schema
-- Apply only to a new project after reviewing the target project and migration.
create extension if not exists pgcrypto;

create type public.project_role as enum ('owner', 'admin', 'researcher', 'viewer');
create type public.research_run_status as enum ('draft', 'awaiting_approval', 'queued', 'researching', 'verifying', 'awaiting_review', 'completed', 'failed', 'cancelled');
create type public.research_task_status as enum ('pending', 'running', 'completed', 'failed', 'skipped');
create type public.report_status as enum ('draft', 'in_review', 'approved', 'published');

create table public.profiles (id uuid primary key references auth.users(id) on delete cascade, display_name text, preferred_language text not null default 'mn' check (preferred_language in ('mn','en')), created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table public.organizations (id uuid primary key default gen_random_uuid(), name text not null, slug text not null unique, created_by uuid not null references auth.users(id), created_at timestamptz not null default now());
create table public.memberships (organization_id uuid not null references public.organizations(id) on delete cascade, user_id uuid not null references auth.users(id) on delete cascade, role public.project_role not null default 'researcher', created_at timestamptz not null default now(), primary key (organization_id,user_id));
create table public.research_projects (id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade, created_by uuid not null references auth.users(id), title text not null, description text, research_language text not null default 'both' check (research_language in ('mn','en','both')), visibility text not null default 'organization' check (visibility in ('private','organization')), archived_at timestamptz, created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table public.research_runs (id uuid primary key default gen_random_uuid(), project_id uuid not null references public.research_projects(id) on delete cascade, created_by uuid not null references auth.users(id), question text not null, objective text, scope jsonb not null default '{}'::jsonb, output_language text not null default 'mn' check (output_language in ('mn','en')), status public.research_run_status not null default 'draft', plan jsonb not null default '[]'::jsonb, progress smallint not null default 0 check (progress between 0 and 100), error_message text, started_at timestamptz, completed_at timestamptz, created_at timestamptz not null default now());
create table public.research_tasks (id uuid primary key default gen_random_uuid(), run_id uuid not null references public.research_runs(id) on delete cascade, agent_name text not null, task_type text not null, input jsonb not null default '{}'::jsonb, output jsonb, status public.research_task_status not null default 'pending', attempts integer not null default 0, created_at timestamptz not null default now(), completed_at timestamptz);
create table public.research_sources (id uuid primary key default gen_random_uuid(), run_id uuid not null references public.research_runs(id) on delete cascade, url text not null, canonical_url text, title text, publisher text, author text, published_at timestamptz, accessed_at timestamptz not null default now(), source_type text, credibility_score numeric(5,2) check (credibility_score between 0 and 100), credibility_notes text, content_hash text, extraction_status text not null default 'pending', metadata jsonb not null default '{}'::jsonb, unique (run_id,url));
create table public.research_findings (id uuid primary key default gen_random_uuid(), run_id uuid not null references public.research_runs(id) on delete cascade, source_id uuid references public.research_sources(id) on delete set null, finding_type text not null check (finding_type in ('fact','interpretation','claim','limitation')), statement text not null, summary text, confidence numeric(5,2) check (confidence between 0 and 100), evidence_excerpt text, created_at timestamptz not null default now());
create table public.research_claims (id uuid primary key default gen_random_uuid(), run_id uuid not null references public.research_runs(id) on delete cascade, statement text not null, verification_status text not null default 'unverified' check (verification_status in ('supported','contradicted','mixed','unverified')), verifier_notes text, created_at timestamptz not null default now());
create table public.research_citations (id uuid primary key default gen_random_uuid(), finding_id uuid not null references public.research_findings(id) on delete cascade, source_id uuid not null references public.research_sources(id) on delete cascade, locator text, quote_excerpt text, created_at timestamptz not null default now(), unique (finding_id,source_id,locator));
create table public.research_reports (id uuid primary key default gen_random_uuid(), run_id uuid not null references public.research_runs(id) on delete cascade, version integer not null default 1, title text not null, language text not null check (language in ('mn','en')), body_markdown text not null default '', status public.report_status not null default 'draft', created_by uuid not null references auth.users(id), created_at timestamptz not null default now(), unique (run_id,version));
create table public.research_reviews (id uuid primary key default gen_random_uuid(), run_id uuid not null references public.research_runs(id) on delete cascade, reviewer_id uuid not null references auth.users(id), decision text not null check (decision in ('approved','changes_requested','rejected')), comments text, created_at timestamptz not null default now());
create table public.usage_logs (id uuid primary key default gen_random_uuid(), organization_id uuid references public.organizations(id) on delete set null, user_id uuid references auth.users(id) on delete set null, run_id uuid references public.research_runs(id) on delete set null, provider text not null, model text, operation text not null, input_tokens bigint not null default 0, output_tokens bigint not null default 0, estimated_cost_usd numeric(12,6) not null default 0, created_at timestamptz not null default now());

create index idx_memberships_user on public.memberships(user_id);
create index idx_projects_org on public.research_projects(organization_id,created_at desc);
create index idx_runs_project on public.research_runs(project_id,created_at desc);
create index idx_tasks_run on public.research_tasks(run_id,created_at);
create index idx_sources_run on public.research_sources(run_id);
create index idx_findings_run on public.research_findings(run_id);
create index idx_reports_run on public.research_reports(run_id,version desc);
create index idx_usage_org on public.usage_logs(organization_id,created_at desc);

create schema if not exists private;
revoke all on schema private from public,anon,authenticated;
create or replace function private.is_org_member(org_id uuid) returns boolean language sql stable security invoker set search_path='' as $$ select exists(select 1 from public.memberships m where m.organization_id=org_id and m.user_id=(select auth.uid())); $$;
create or replace function private.has_org_role(org_id uuid,allowed_roles public.project_role[]) returns boolean language sql stable security invoker set search_path='' as $$ select exists(select 1 from public.memberships m where m.organization_id=org_id and m.user_id=(select auth.uid()) and m.role=any(allowed_roles)); $$;
grant usage on schema private to authenticated;
grant execute on function private.is_org_member(uuid) to authenticated;
grant execute on function private.has_org_role(uuid,public.project_role[]) to authenticated;

alter table public.profiles enable row level security;
alter table public.organizations enable row level security;
alter table public.memberships enable row level security;
alter table public.research_projects enable row level security;
alter table public.research_runs enable row level security;
alter table public.research_tasks enable row level security;
alter table public.research_sources enable row level security;
alter table public.research_findings enable row level security;
alter table public.research_claims enable row level security;
alter table public.research_citations enable row level security;
alter table public.research_reports enable row level security;
alter table public.research_reviews enable row level security;
alter table public.usage_logs enable row level security;

create policy profile_select_own on public.profiles for select to authenticated using (id=(select auth.uid()));
create policy profile_update_own on public.profiles for update to authenticated using (id=(select auth.uid())) with check (id=(select auth.uid()));
create policy organization_read_member on public.organizations for select to authenticated using (private.is_org_member(id));
create policy organization_create_authenticated on public.organizations for insert to authenticated with check (created_by=(select auth.uid()));
create policy membership_read_org_member on public.memberships for select to authenticated using (private.is_org_member(organization_id));
create policy membership_insert_admin on public.memberships for insert to authenticated with check (user_id=(select auth.uid()) and role='owner' and exists(select 1 from public.organizations o where o.id=organization_id and o.created_by=(select auth.uid())));
create policy projects_read_member on public.research_projects for select to authenticated using (created_by=(select auth.uid()) or (visibility='organization' and private.is_org_member(organization_id)));
create policy projects_insert_member on public.research_projects for insert to authenticated with check (created_by=(select auth.uid()) and private.has_org_role(organization_id,array['owner','admin','researcher']::public.project_role[]));
create policy projects_update_admin_or_creator on public.research_projects for update to authenticated using (created_by=(select auth.uid()) or private.has_org_role(organization_id,array['owner','admin']::public.project_role[])) with check (created_by=(select auth.uid()) or private.has_org_role(organization_id,array['owner','admin']::public.project_role[]));
create policy projects_delete_admin_or_creator on public.research_projects for delete to authenticated using (created_by=(select auth.uid()) or private.has_org_role(organization_id,array['owner','admin']::public.project_role[]));
create policy runs_read_project_member on public.research_runs for select to authenticated using (exists(select 1 from public.research_projects p where p.id=project_id and (p.created_by=(select auth.uid()) or (p.visibility='organization' and private.is_org_member(p.organization_id)))));
create policy runs_insert_project_researcher on public.research_runs for insert to authenticated with check (created_by=(select auth.uid()) and exists(select 1 from public.research_projects p where p.id=project_id and (p.created_by=(select auth.uid()) or private.has_org_role(p.organization_id,array['owner','admin','researcher']::public.project_role[]))));
create policy runs_update_creator_or_admin on public.research_runs for update to authenticated using (created_by=(select auth.uid()) or exists(select 1 from public.research_projects p where p.id=project_id and private.has_org_role(p.organization_id,array['owner','admin']::public.project_role[]))) with check (created_by=(select auth.uid()) or exists(select 1 from public.research_projects p where p.id=project_id and private.has_org_role(p.organization_id,array['owner','admin']::public.project_role[])));
create policy tasks_read_run_member on public.research_tasks for select to authenticated using (exists(select 1 from public.research_runs r where r.id=run_id and (r.created_by=(select auth.uid()) or exists(select 1 from public.research_projects p where p.id=r.project_id and private.is_org_member(p.organization_id)))));
create policy sources_read_run_member on public.research_sources for select to authenticated using (exists(select 1 from public.research_runs r where r.id=run_id and (r.created_by=(select auth.uid()) or exists(select 1 from public.research_projects p where p.id=r.project_id and private.is_org_member(p.organization_id)))));
create policy findings_read_run_member on public.research_findings for select to authenticated using (exists(select 1 from public.research_runs r where r.id=run_id and (r.created_by=(select auth.uid()) or exists(select 1 from public.research_projects p where p.id=r.project_id and private.is_org_member(p.organization_id)))));
create policy claims_read_run_member on public.research_claims for select to authenticated using (exists(select 1 from public.research_runs r where r.id=run_id and (r.created_by=(select auth.uid()) or exists(select 1 from public.research_projects p where p.id=r.project_id and private.is_org_member(p.organization_id)))));
create policy citations_read_run_member on public.research_citations for select to authenticated using (exists(select 1 from public.research_findings f join public.research_runs r on r.id=f.run_id where f.id=finding_id and (r.created_by=(select auth.uid()) or exists(select 1 from public.research_projects p where p.id=r.project_id and private.is_org_member(p.organization_id)))));
create policy reports_read_run_member on public.research_reports for select to authenticated using (exists(select 1 from public.research_runs r where r.id=run_id and (r.created_by=(select auth.uid()) or exists(select 1 from public.research_projects p where p.id=r.project_id and private.is_org_member(p.organization_id)))));
create policy reviews_read_run_member on public.research_reviews for select to authenticated using (reviewer_id=(select auth.uid()) or exists(select 1 from public.research_runs r join public.research_projects p on p.id=r.project_id where r.id=run_id and private.is_org_member(p.organization_id)));
create policy reviews_insert_own on public.research_reviews for insert to authenticated with check (reviewer_id=(select auth.uid()) and exists(select 1 from public.research_runs r join public.research_projects p on p.id=r.project_id where r.id=run_id and (r.created_by=(select auth.uid()) or private.is_org_member(p.organization_id))));
create policy usage_read_own_or_org_admin on public.usage_logs for select to authenticated using (user_id=(select auth.uid()) or private.has_org_role(organization_id,array['owner','admin']::public.project_role[]));

grant select,update on public.profiles to authenticated;
grant select,insert,update,delete on public.organizations,public.memberships,public.research_projects to authenticated;
grant select,insert,update on public.research_runs to authenticated;
grant select on public.research_tasks,public.research_sources,public.research_findings,public.research_claims,public.research_citations,public.research_reports,public.research_reviews,public.usage_logs to authenticated;
grant insert on public.research_reviews to authenticated;
