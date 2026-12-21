-- Maison Meakaela · Phase 0 foundation
-- Private by default: every HQ table is locked to the owner role via Row-Level Security.

create type app_role as enum ('owner', 'family_viewer', 'family_contributor', 'delegate');

-- ───────── Profiles ─────────
create table profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  email text,
  display_name text,
  role app_role not null default 'family_viewer',
  created_at timestamptz not null default now()
);

-- Any new auth user starts with the lowest-privilege role. Owner is granted manually.
create function handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into profiles (id, email, role) values (new.id, new.email, 'family_viewer')
  on conflict (id) do nothing;
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function handle_new_user();

-- Prevent anyone signed in through the app from changing a role (even their own).
create function block_role_change() returns trigger
language plpgsql as $$
begin
  if new.role is distinct from old.role and auth.uid() is not null then
    raise exception 'role changes are not permitted from the application';
  end if;
  return new;
end $$;
create trigger profiles_block_role_change before update on profiles
  for each row execute function block_role_change();

create function is_owner() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles where id = auth.uid() and role = 'owner');
$$;

alter table profiles enable row level security;
create policy profiles_read on profiles for select using (id = auth.uid() or is_owner());
create policy profiles_update_self on profiles for update
  using (id = auth.uid()) with check (id = auth.uid());

-- ───────── Departments ─────────
create table departments (
  id smallint primary key,
  name text not null unique,
  slug text not null unique,
  description text,
  sort smallint not null unique
);

insert into departments (id, name, slug, sort, description) values
 (1,  'Executive Office',            'executive-office',   1, 'Strategic planning, goals, major decisions, project oversight, weekly and monthly executive reviews.'),
 (2,  'Finance & Administration',    'finance-admin',      2, 'Bills, budgeting, expenses, income, debt management, savings, subscriptions and financial planning.'),
 (3,  'Employment & Revenue',        'employment-revenue', 3, 'Caregiving, Rover, shift work, client management, bookings, networking, invoices and income tracking.'),
 (4,  'Academic Affairs',            'academic-affairs',   4, 'UMass Boston, course schedules, assignments, grades, GPA, tuition and academic deadlines.'),
 (5,  'Medical Career Development',  'medical-career',     5, 'MCAT preparation, certifications, research, premedical requirements, shadowing and extracurricular involvement.'),
 (6,  'FAMD Services',               'famd-services',      6, 'Business development, consulting services, clients, marketing, operations and networking.'),
 (7,  'FAMD Youth Program',          'famd-youth',         7, 'Mentorship administration, program development, fundraising, grants and scholarship initiatives.'),
 (8,  'SG Productions',              'sg-productions',     8, 'Solenne, publishing, book development, creative products and marketing.'),
 (9,  'MKD Archive & Media',         'mkd-archive',        9, 'Content production, social media, The Devenir Diaries, brand partnerships and editorial planning.'),
 (10, 'Household Operations',        'household',         10, 'Household inventory, organization, housing, cleaning, maintenance, groceries, renovations and household budgeting.'),
 (11, 'Health & Personal Care',      'health-personal',   11, 'Appointment management, personal care routines, beauty maintenance, wellness tracking and private records.'),
 (12, 'Family & Social Affairs',     'family-social',     12, 'Family commitments, birthdays, gatherings, relationships, social activities and private family updates.'),
 (13, 'Personal Development',        'personal-dev',      13, 'Faith, prayer, Bible study, languages, hobbies, fitness, reading and leisure.');

-- ───────── Projects & tasks ─────────
create table projects (
  id uuid primary key default gen_random_uuid(),
  dept_id smallint not null references departments (id),
  name text not null,
  notes text,
  created_at timestamptz not null default now(),
  unique (dept_id, name)
);

create table tasks (
  id uuid primary key default gen_random_uuid(),
  task_code text not null unique check (task_code ~ '^T[0-9]{3,}$'),   -- stable ID shared across every integration
  dept_id smallint not null references departments (id),
  project_id uuid references projects (id),
  title text not null,
  priority text not null check (priority in ('P0','P1','P2','P3','P4')),
  start_date date,
  due_date date,
  date_basis text,                                                      -- original wording from the source sheet, never altered
  deadline_type text not null default 'proposed' check (deadline_type in ('confirmed','proposed')),
  status text not null default 'Not started'
    check (status in ('Not started','In progress','Blocked','Complete','Deferred')),
  progress_pct smallint not null default 0 check (progress_pct between 0 and 100),
  est_cost numeric(12,2),
  actual_cost numeric(12,2),
  notes text,
  source text,
  recurrence_rule text,
  is_private boolean not null default false,
  source_ref jsonb,                                                     -- untouched original row, for audit
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (due_date is null or start_date is null or due_date >= start_date)
);
create index tasks_dept_idx on tasks (dept_id);
create index tasks_due_idx on tasks (due_date);
create index tasks_project_idx on tasks (project_id);

create table task_dependencies (
  task_id uuid not null references tasks (id) on delete cascade,
  depends_on_id uuid not null references tasks (id) on delete cascade,
  primary key (task_id, depends_on_id),
  check (task_id <> depends_on_id)
);

create function touch_updated_at() returns trigger language plpgsql as $$
begin new.updated_at = now(); return new; end $$;
create trigger tasks_touch before update on tasks for each row execute function touch_updated_at();

-- Raw spreadsheet rows land here first and are never edited.
create table import_staging (
  id bigint generated always as identity primary key,
  batch text not null,
  sheet text not null,
  row_number int not null,
  raw jsonb not null,
  imported_at timestamptz not null default now()
);

create table audit_log (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  actor uuid,
  action text not null,
  entity text,
  entity_id text,
  detail jsonb
);

-- ───────── Row-Level Security: owner only ─────────
alter table departments       enable row level security;
alter table projects          enable row level security;
alter table tasks             enable row level security;
alter table task_dependencies enable row level security;
alter table import_staging    enable row level security;
alter table audit_log         enable row level security;

create policy owner_all on departments       for all using (is_owner()) with check (is_owner());
create policy owner_all on projects          for all using (is_owner()) with check (is_owner());
create policy owner_all on tasks             for all using (is_owner()) with check (is_owner());
create policy owner_all on task_dependencies for all using (is_owner()) with check (is_owner());
create policy owner_all on import_staging    for all using (is_owner()) with check (is_owner());
create policy owner_read on audit_log        for select using (is_owner());

-- ───────── Computed views (calculated live, never stored) ─────────
-- "Today" is Boston time. Logic mirrors the original spreadsheet's Deadline indicator exactly.
create view tasks_computed with (security_invoker = true) as
select
  t.*,
  d.name as dept_name,
  p.name as project_name,
  case
    when t.status = 'Complete' then 'COMPLETE'
    when t.status = 'Deferred' then 'DEFERRED'
    when t.due_date is null then 'NO DATE'
    when t.due_date < (now() at time zone 'America/New_York')::date then 'OVERDUE'
    when t.due_date = (now() at time zone 'America/New_York')::date then 'DUE TODAY'
    when t.due_date <= (now() at time zone 'America/New_York')::date + 7 then 'NEXT 7 DAYS'
    else 'SCHEDULED'
  end as deadline_indicator,
  case when t.status = 'Complete' or t.due_date is null then null
       else t.due_date - (now() at time zone 'America/New_York')::date end as days_remaining
from tasks t
join departments d on d.id = t.dept_id
left join projects p on p.id = t.project_id;

create view project_progress with (security_invoker = true) as
select
  p.id, p.name, d.name as dept_name,
  count(t.id) as total,
  count(t.id) filter (where t.status = 'Complete') as complete,
  case when count(t.id) = 0 then 0
       else round(count(t.id) filter (where t.status = 'Complete')::numeric / count(t.id), 4) end as progress,
  max(t.due_date) as target_date,
  count(t.id) filter (where tc.deadline_indicator = 'OVERDUE') as overdue
from projects p
join departments d on d.id = p.dept_id
left join tasks t on t.project_id = p.id
left join tasks_computed tc on tc.id = t.id
group by p.id, p.name, d.name;
