-- Reforça o bloqueio de exclusão de OS que seja, ela própria, um retorno de reincidência
-- ou que tenha anexos vinculados a revisões.
CREATE OR REPLACE FUNCTION omega_private.omega_os_validar_delete()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
SET row_security = off
AS $function$
BEGIN
  IF pg_trigger_depth() > 1
     AND coalesce(auth.jwt() ->> 'role', '') = 'authenticated'
     AND omega_private.omega_pode_gerenciar_usuarios()
  THEN
    RETURN OLD;
  END IF;

  IF coalesce(auth.jwt() ->> 'role', '') = 'service_role' THEN
    RETURN OLD;
  END IF;

  IF OLD.retorno_de IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.revisoes r WHERE r.os_id = OLD.id)
     OR EXISTS (
       SELECT 1 FROM public.anexos a
       WHERE a.os_id = OLD.id AND a.revisao_id IS NOT NULL
     )
  THEN
    RAISE EXCEPTION 'Esta OS possui vínculo com revisão ou anexo de revisão. Preserve o histórico.'
      USING ERRCODE = '23503';
  END IF;

  IF jsonb_typeof(coalesce(OLD.retornos, '[]'::jsonb)) = 'array'
     AND jsonb_array_length(coalesce(OLD.retornos, '[]'::jsonb)) > 0
  THEN
    RAISE EXCEPTION 'Esta OS possui eventos de reabertura. Preserve o histórico de reincidência.'
      USING ERRCODE = '23503';
  END IF;

  RETURN OLD;
END;
$function$;

DROP POLICY IF EXISTS omega_veiculos_excluir_sem_historico_ou_marcos ON public.veiculos;
CREATE POLICY omega_veiculos_excluir_sem_historico_ou_marcos
ON public.veiculos FOR DELETE TO authenticated
USING (
  omega_private.omega_usuario_ativo()
  AND (
    omega_private.omega_pode_excluir_revisao()
    OR (
      NOT EXISTS (
        SELECT 1 FROM public.revisoes r
        WHERE r.veiculo_id = veiculos.id
      )
      AND NOT EXISTS (
        SELECT 1 FROM public.ordens_servico o
        WHERE o.veiculo_id = veiculos.id
          AND (
            o.retorno_de IS NOT NULL
            OR (jsonb_typeof(coalesce(o.retornos, '[]'::jsonb)) = 'array'
                AND jsonb_array_length(coalesce(o.retornos, '[]'::jsonb)) > 0)
          )
      )
    )
  )
);
