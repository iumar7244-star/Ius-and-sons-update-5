-- ============================================================
-- IUS AND SONS — School Results Management Platform
-- Supabase schema (run in Supabase SQL Editor, top to bottom)
-- ============================================================

create extension if not exists "pgcrypto";

-- ---------- SCHOOLS ----------
create table if not exists schools (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  location text,
  badge_url text,
  owner_id uuid references auth.users(id) on delete set null,
  created_at timestamptz default now()
);

-- ---------- PROFILES (one row per auth user, links user -> school) ----------
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  school_id uuid references schools(id) on delete cascade,
  full_name text,
  role text not null default 'admin' check (role in ('admin','teacher')),
  created_at timestamptz default now()
);

-- ---------- ACADEMIC YEARS ----------
create table if not exists academic_years (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id) on delete cascade,
  year int not null,
  status text not null default 'active' check (status in ('active','closed')),
  created_at timestamptz default now(),
  unique (school_id, year)
);

-- ---------- CLASSES & STREAMS ----------
create table if not exists classes (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id) on delete cascade,
  name text not null,               -- e.g. "Senior 2"
  created_at timestamptz default now()
);

create table if not exists streams (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references classes(id) on delete cascade,
  name text not null,               -- e.g. "East"
  created_at timestamptz default now()
);

-- ---------- SUBJECTS ----------
create table if not exists subjects (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id) on delete cascade,
  name text not null,
  created_at timestamptz default now()
);

create table if not exists class_subjects (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references classes(id) on delete cascade,
  subject_id uuid not null references subjects(id) on delete cascade,
  unique (class_id, subject_id)
);

-- ---------- STUDENTS (permanent identity) ----------
create table if not exists students (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id) on delete cascade,
  student_code text not null,        -- e.g. STU-000001, permanent
  full_name text not null,
  gender text,
  created_at timestamptz default now(),
  unique (school_id, student_code)
);

-- Where a student sits in a given academic year (this is what changes year to year)
create table if not exists student_placements (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references students(id) on delete cascade,
  academic_year_id uuid not null references academic_years(id) on delete cascade,
  class_id uuid not null references classes(id) on delete cascade,
  stream_id uuid references streams(id) on delete set null,
  created_at timestamptz default now(),
  unique (student_id, academic_year_id)
);

-- ---------- RESULTS ----------
create table if not exists results (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id) on delete cascade,
  student_id uuid not null references students(id) on delete cascade,
  subject_id uuid not null references subjects(id) on delete cascade,
  academic_year_id uuid not null references academic_years(id) on delete cascade,
  class_id uuid not null references classes(id) on delete cascade,
  term text not null check (term in ('Term 1','Term 2','Term 3')),
  assessment_type text not null check (assessment_type in ('MIDTERM','END_TERM')),
  marks numeric not null check (marks >= 0 and marks <= 100),
  grade text,
  entered_by uuid references auth.users(id),
  created_at timestamptz default now(),
  updated_at timestamptz default now(),
  unique (student_id, subject_id, academic_year_id, term, assessment_type)
);

-- ---------- ACTIVITY LOG (audit trail) ----------
create table if not exists activity_logs (
  id uuid primary key default gen_random_uuid(),
  school_id uuid not null references schools(id) on delete cascade,
  user_id uuid references auth.users(id),
  action text not null,             -- e.g. "Updated Mathematics mark: 67 -> 72"
  details jsonb,
  created_at timestamptz default now()
);

-- ============================================================
-- ROW LEVEL SECURITY — every school only ever sees its own data
-- ============================================================

alter table schools enable row level security;
alter table profiles enable row level security;
alter table academic_years enable row level security;
alter table classes enable row level security;
alter table streams enable row level security;
alter table subjects enable row level security;
alter table class_subjects enable row level security;
alter table students enable row level security;
alter table student_placements enable row level security;
alter table results enable row level security;
alter table activity_logs enable row level security;

-- Helper: current user's school_id
create or replace function current_school_id()
returns uuid
language sql stable
as $$
  select school_id from profiles where id = auth.uid();
$$;

-- schools: a user can see/update only their own school
create policy "school select" on schools for select using (id = current_school_id());
create policy "school update" on schools for update using (id = current_school_id());
create policy "school insert (self-registration)" on schools for insert with check (owner_id = auth.uid());

-- profiles: a user can see profiles in their own school, and insert/update their own row
create policy "profiles select same school" on profiles for select using (school_id = current_school_id());
create policy "profiles insert self" on profiles for insert with check (id = auth.uid());
create policy "profiles update self" on profiles for update using (id = auth.uid());

-- generic per-school policy, applied to each table below
create policy "academic_years all" on academic_years for all
  using (school_id = current_school_id()) with check (school_id = current_school_id());

create policy "classes all" on classes for all
  using (school_id = current_school_id()) with check (school_id = current_school_id());

create policy "streams all" on streams for all
  using (class_id in (select id from classes where school_id = current_school_id()))
  with check (class_id in (select id from classes where school_id = current_school_id()));

create policy "subjects all" on subjects for all
  using (school_id = current_school_id()) with check (school_id = current_school_id());

create policy "class_subjects all" on class_subjects for all
  using (class_id in (select id from classes where school_id = current_school_id()))
  with check (class_id in (select id from classes where school_id = current_school_id()));

create policy "students all" on students for all
  using (school_id = current_school_id()) with check (school_id = current_school_id());

create policy "student_placements all" on student_placements for all
  using (student_id in (select id from students where school_id = current_school_id()))
  with check (student_id in (select id from students where school_id = current_school_id()));

create policy "results all" on results for all
  using (school_id = current_school_id()) with check (school_id = current_school_id());

create policy "activity_logs all" on activity_logs for all
  using (school_id = current_school_id()) with check (school_id = current_school_id());

-- ============================================================
-- STORAGE for school badges (run once; safe to re-run)
-- ============================================================
insert into storage.buckets (id, name, public)
  values ('badges', 'badges', true)
  on conflict (id) do nothing;

create policy "badge public read" on storage.objects for select using (bucket_id = 'badges');
create policy "badge auth upload" on storage.objects for insert with check (bucket_id = 'badges' and auth.role() = 'authenticated');
create policy "badge auth update" on storage.objects for update using (bucket_id = 'badges' and auth.role() = 'authenticated');
