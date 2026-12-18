-- Sheikh Osama Quran manager data, isolated per authenticated manager.
create table if not exists public.quran_data (
  owner_id uuid primary key references auth.users(id) on delete cascade,
  payload jsonb not null default '{"students":[],"lessons":[]}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.quran_data enable row level security;

drop policy if exists "owners can read quran data" on public.quran_data;
create policy "owners can read quran data"
  on public.quran_data for select to authenticated using (auth.uid() = owner_id);

drop policy if exists "owners can insert quran data" on public.quran_data;
create policy "owners can insert quran data"
  on public.quran_data for insert to authenticated with check (auth.uid() = owner_id);

drop policy if exists "owners can update quran data" on public.quran_data;
create policy "owners can update quran data"
  on public.quran_data for update to authenticated using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

grant select, insert, update on public.quran_data to authenticated;

-- A verified phone session receives only its own student's data.
drop function if exists public.get_student_portal(text);
create or replace function public.get_student_portal_for_current_user()
returns jsonb
language sql
stable
security definer
set search_path = public, pg_temp
as $function$
  select jsonb_build_object(
    'student', jsonb_build_object(
      'name', s.student->>'name',
      'group', s.student->>'group',
      'level', s.student->>'level',
      'progress', case when coalesce(s.student->>'progress','') ~ '^[0-9]{1,3}$' then (s.student->>'progress')::integer else 0 end,
      'next', s.student->>'next'
    ),
    'lessons', coalesce((
      select jsonb_agg(jsonb_build_object(
        'date', l.lesson->>'date',
        'time', l.lesson->>'time',
        'surah', l.lesson->>'surah',
        'range', l.lesson->>'range'
      ) order by l.lesson->>'date', l.lesson->>'time')
      from jsonb_array_elements(coalesce(d.payload->'lessons','[]'::jsonb)) as l(lesson)
      where l.lesson->>'student' = s.student->>'name'
        and l.lesson->>'state' = 'قادمة'
    ), '[]'::jsonb)
  )
  from auth.users u
  join public.quran_data d on true
  cross join lateral jsonb_array_elements(coalesce(d.payload->'students','[]'::jsonb)) as s(student)
  where u.id = auth.uid()
    and u.phone_confirmed_at is not null
    and length(regexp_replace(coalesce(u.phone,''),'\D','','g')) >= 10
    and regexp_replace(coalesce(s.student->>'phone',''),'\D','','g') = regexp_replace(u.phone,'\D','','g')
  limit 1;
$function$;

revoke all on function public.get_student_portal_for_current_user() from public;
grant execute on function public.get_student_portal_for_current_user() to authenticated;
