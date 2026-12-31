-- eBilimMarkaz: o‘qituvchi yuborgan oddiy xabarlar
create table if not exists public.student_messages (
  id uuid primary key default gen_random_uuid(),
  group_id uuid not null references public.study_groups(id) on delete cascade,
  student_id uuid not null references public.students(id) on delete cascade,
  sender_id uuid not null references auth.users(id) on delete cascade,
  message text not null check (char_length(message) between 1 and 1500),
  created_at timestamptz not null default now()
);

create index if not exists student_messages_student_created_idx
  on public.student_messages(student_id, created_at desc);
create index if not exists student_messages_group_created_idx
  on public.student_messages(group_id, created_at desc);

alter table public.student_messages enable row level security;

drop policy if exists "student reads own messages" on public.student_messages;
create policy "student reads own messages"
on public.student_messages for select to authenticated
using (
  exists (
    select 1 from public.students s
    where s.id = student_messages.student_id
      and s.auth_user_id = auth.uid()
      and s.group_id = student_messages.group_id
  )
);

drop policy if exists "teacher reads messages in own groups" on public.student_messages;
create policy "teacher reads messages in own groups"
on public.student_messages for select to authenticated
using (
  exists (
    select 1
    from public.study_groups g
    join public.profiles p on p.center_id = g.center_id
    where g.id = student_messages.group_id
      and p.id = auth.uid()
      and p.role = 'teacher'
  )
);

drop policy if exists "teacher sends messages to own group students" on public.student_messages;
create policy "teacher sends messages to own group students"
on public.student_messages for insert to authenticated
with check (
  sender_id = auth.uid()
  and exists (
    select 1
    from public.study_groups g
    join public.profiles p on p.center_id = g.center_id
    join public.students s on s.group_id = g.id
    where g.id = student_messages.group_id
      and s.id = student_messages.student_id
      and p.id = auth.uid()
      and p.role = 'teacher'
  )
);

grant select, insert on public.student_messages to authenticated;
