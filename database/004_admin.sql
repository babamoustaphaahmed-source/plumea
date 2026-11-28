-- Validation d'une oeuvre par l'administrateur
create or replace function public.valider_oeuvre(p_work_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Accès réservé à l''administrateur';
  end if;

  update public.works
  set statut = 'publie', motif_rejet = null, validated_at = now()
  where id = p_work_id and statut = 'en_attente';

  if not found then
    raise exception 'Oeuvre introuvable ou non en attente de validation';
  end if;
end;
$$;

-- Rejet d'une oeuvre, avec un motif obligatoire
create or replace function public.rejeter_oeuvre(p_work_id uuid, p_motif text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_admin() then
    raise exception 'Accès réservé à l''administrateur';
  end if;

  if p_motif is null or char_length(trim(p_motif)) = 0 then
    raise exception 'Le motif du rejet est obligatoire';
  end if;

  update public.works
  set statut = 'rejete', motif_rejet = trim(p_motif), validated_at = null
  where id = p_work_id and statut = 'en_attente';

  if not found then
    raise exception 'Oeuvre introuvable ou non en attente de validation';
  end if;
end;
$$;

-- Seuls les membres connectés peuvent appeler ces fonctions
revoke execute on function public.valider_oeuvre(uuid) from public, anon;
revoke execute on function public.rejeter_oeuvre(uuid, text) from public, anon;
grant execute on function public.valider_oeuvre(uuid) to authenticated;
grant execute on function public.rejeter_oeuvre(uuid, text) to authenticated;