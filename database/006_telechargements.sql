create or replace function public.incrementer_telechargements(p_work_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.works
  set nb_telechargements = nb_telechargements + 1
  where id = p_work_id and statut = 'publie';
$$;

revoke execute on function public.incrementer_telechargements(uuid) from public, anon;
grant execute on function public.incrementer_telechargements(uuid) to authenticated;