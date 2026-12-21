-- Run this in Supabase SQL Editor.
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);
create table if not exists public.projects (
  id text primary key,
  title text not null,
  subtitle text default '',
  image_url text default '',
  accent_a text default '#bdbdb7',
  accent_b text default '#777777',
  accent_c text default '#e5e5e1',
  description jsonb not null default '[]'::jsonb,
  tags jsonb not null default '[]'::jsonb,
  links jsonb not null default '[]'::jsonb,
  published boolean not null default true,
  sort_order integer not null default 0,
  updated_at timestamptz not null default now()
);
create table if not exists public.blogs (
  id text primary key,
  title text not null,
  date_label text default '',
  summary text default '',
  image_url text default '',
  url text default '',
  accent_a text default '#bdbdb7',
  accent_b text default '#777777',
  accent_c text default '#e5e5e1',
  published boolean not null default false,
  sort_order integer not null default 0,
  updated_at timestamptz not null default now()
);

alter table public.admins enable row level security;
alter table public.projects enable row level security;
alter table public.blogs enable row level security;

-- Admin users can identify themselves; only listed admins can manage content.
drop policy if exists "admins can read own row" on public.admins;
create policy "admins can read own row" on public.admins for select to authenticated using (user_id = auth.uid());

drop policy if exists "public reads published projects" on public.projects;
create policy "public reads published projects" on public.projects for select to anon, authenticated using (published = true);
drop policy if exists "admins manage projects" on public.projects;
create policy "admins manage projects" on public.projects for all to authenticated
using (exists (select 1 from public.admins where user_id = auth.uid()))
with check (exists (select 1 from public.admins where user_id = auth.uid()));

drop policy if exists "public reads published blogs" on public.blogs;
create policy "public reads published blogs" on public.blogs for select to anon, authenticated using (published = true);
drop policy if exists "admins manage blogs" on public.blogs;
create policy "admins manage blogs" on public.blogs for all to authenticated
using (exists (select 1 from public.admins where user_id = auth.uid()))
with check (exists (select 1 from public.admins where user_id = auth.uid()));

-- After creating your account in the dashboard, run this separately with your Auth user UUID:
-- insert into public.admins (user_id) values ('PASTE-YOUR-AUTH-USER-UUID-HERE');


-- Public portfolio image storage. Uploads and changes are restricted to allowlisted admins.
insert into storage.buckets (id, name, public)
values ('portfolio-media', 'portfolio-media', true)
on conflict (id) do update set public = true;

drop policy if exists "Public can view portfolio media" on storage.objects;
create policy "Public can view portfolio media"
on storage.objects for select to public
using (bucket_id = 'portfolio-media');

drop policy if exists "Admins upload portfolio media" on storage.objects;
create policy "Admins upload portfolio media"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'portfolio-media'
  and exists (select 1 from public.admins where user_id = auth.uid())
);

drop policy if exists "Admins update portfolio media" on storage.objects;
create policy "Admins update portfolio media"
on storage.objects for update to authenticated
using (
  bucket_id = 'portfolio-media'
  and exists (select 1 from public.admins where user_id = auth.uid())
)
with check (
  bucket_id = 'portfolio-media'
  and exists (select 1 from public.admins where user_id = auth.uid())
);

drop policy if exists "Admins delete portfolio media" on storage.objects;
create policy "Admins delete portfolio media"
on storage.objects for delete to authenticated
using (
  bucket_id = 'portfolio-media'
  and exists (select 1 from public.admins where user_id = auth.uid())
);


-- Competitions and certificates (the stacking cards).
create table if not exists public.achievements (
  id text primary key,
  kind text not null default 'Certification',
  title text not null,
  meta text default '',
  summary text default '',
  link_url text default '',
  link_label text default 'View Certificate',
  published boolean not null default true,
  sort_order integer not null default 0,
  updated_at timestamptz not null default now()
);
alter table public.achievements enable row level security;

drop policy if exists "public reads published achievements" on public.achievements;
create policy "public reads published achievements" on public.achievements for select to anon, authenticated using (published = true);
drop policy if exists "admins manage achievements" on public.achievements;
create policy "admins manage achievements" on public.achievements for all to authenticated
using (exists (select 1 from public.admins where user_id = auth.uid()))
with check (exists (select 1 from public.admins where user_id = auth.uid()));

-- Your current four cards. Rows that already exist are left as they are.
insert into public.achievements (id, kind, title, meta, summary, link_url, link_label, sort_order) values
('techolution-company-hackathon','Competition','Techolution Company Hackathon','Finalist · UX Designer · 2026','Designed an end-to-end UX workflow and interface for a workforce resource allocation platform, advancing to the finalist round.','','',1),
('rajasthan-royals-superr-selector-season-2','Competition','Rajasthan Royals SupeRR Selector (Season 2)','Participant & Analytics Submission · 2026','Developed an 11-slide statistical methodology and T20 match-pressure index presentation with sample-size adjustments.','','',2),
('nptel-business-intelligence-analytics','Certification','NPTEL: Business Intelligence & Analytics','Elite Certified · 2026','Earned Elite certification covering data warehousing, OLAP, business analytics frameworks, and decision modeling.','https://drive.google.com/file/d/1pK5QbfC5OQfXHHX8VOjrZihGwzWoY-Et/view?usp=sharing','View Certificate',3),
('nptel-augmented-design-thinking-using-hci','Certification','NPTEL: Augmented Design-Thinking Using HCI','Top 5% Certified · 2026','Ranked in the Top 5% nationwide in human-computer interaction, user research, prototyping, and Augmented design.','https://drive.google.com/file/d/1Uo9ebDXASRQ4AZQIfliq9wVKZqn-CHbj/view?usp=sharing','View Certificate',4)
on conflict (id) do nothing;

-- Clears the two stand-in links if an earlier version of this script added them.
update public.achievements set link_url = '', link_label = ''
where link_url in ('https://drive.google.com/drive/folders/1dRyZo4lO45F9gYJTXkWVWn-Ic0s-MRpK?usp=sharing', '#t20-cricket-analytics');
