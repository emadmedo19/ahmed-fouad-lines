-- احمد فؤاد | إدارة الخطوط والباقات
-- شغّل هذا الملف من Supabase Dashboard > SQL Editor بعد إنشاء مشروعك.
create table if not exists public.store_data (
  id integer generated always as identity primary key,
  owner_id uuid not null unique references auth.users(id) on delete cascade,
  payload jsonb not null default '{"prices":{},"customers":[],"purchases":[]}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.store_data enable row level security;

-- الحساب خاص بتاجر واحد حاليًا: يقتصر الوصول على المستخدمين المسجلين.
drop policy if exists "authenticated users can read store data" on public.store_data;
create policy "authenticated users can read store data"
  on public.store_data for select to authenticated using (auth.uid() = owner_id);
drop policy if exists "authenticated users can insert store data" on public.store_data;
create policy "authenticated users can insert store data"
  on public.store_data for insert to authenticated with check (auth.uid() = owner_id);
drop policy if exists "authenticated users can update store data" on public.store_data;
create policy "authenticated users can update store data"
  on public.store_data for update to authenticated using (auth.uid() = owner_id) with check (auth.uid() = owner_id);
