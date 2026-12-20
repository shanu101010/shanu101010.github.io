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
