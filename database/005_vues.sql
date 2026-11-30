create or replace function public.incrementer_vues(p_work_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.works
  set nb_vues = nb_vues + 1
  where id = p_work_id and statut = 'publie';
$$;

revoke execute on function public.incrementer_vues(uuid) from public, anon;
grant execute on function public.incrementer_vues(uuid) to authenticated;