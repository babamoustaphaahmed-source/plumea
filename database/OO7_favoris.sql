create type public.list_kind as enum ('favori', 'plus_tard');

create table public.favorites (
  user_id uuid not null default auth.uid()
    references public.profiles (id) on delete cascade,
  work_id uuid not null
    references public.works (id) on delete cascade,
  kind public.list_kind not null,
  created_at timestamptz not null default now(),
  primary key (user_id, work_id, kind)
);

create index favorites_user_idx
  on public.favorites (user_id, kind, created_at desc);

alter table public.favorites enable row level security;

create policy "favorites_lecture"
  on public.favorites for select
  to authenticated
  using (user_id = auth.uid());

create policy "favorites_ajout"
  on public.favorites for insert
  to authenticated
  with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.works w
      where w.id = work_id and w.statut = 'publie'
    )
  );

create policy "favorites_suppression"
  on public.favorites for delete
  to authenticated
  using (user_id = auth.uid());