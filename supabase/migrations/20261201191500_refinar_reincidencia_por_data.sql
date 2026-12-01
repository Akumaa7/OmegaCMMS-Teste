-- Refinamento: numa OS reaberta, somente revisões anteriores ao evento de retorno
-- são consideradas envolvidas na reincidência. A revisão criada depois do retorno
-- para corrigir o problema volta a seguir a regra normal das 24 horas.
CREATE OR REPLACE FUNCTION omega_private.omega_revisao_tem_reincidencia(p_revisao_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
SET row_security = off
AS $function$
  SELECT
    EXISTS (
      SELECT 1 FROM public.revisoes r
      WHERE r.id = p_revisao_id AND r.retorno_de IS NOT NULL
    )
    OR EXISTS (
      SELECT 1 FROM public.revisoes r
      WHERE r.retorno_de = p_revisao_id
    )
    OR EXISTS (
      SELECT 1 FROM public.ordens_servico o
      WHERE o.retorno_de = p_revisao_id
    )
    OR EXISTS (
      SELECT 1
      FROM public.revisoes r
      JOIN public.ordens_servico o ON o.id = r.os_id
      CROSS JOIN LATERAL jsonb_array_elements(
        CASE WHEN jsonb_typeof(coalesce(o.retornos, '[]'::jsonb)) = 'array'
             THEN coalesce(o.retornos, '[]'::jsonb) ELSE '[]'::jsonb END
      ) ev
      WHERE r.id = p_revisao_id
        AND ev ->> 'tipo' = 'reabertura'
        AND (
          r.registrada_em IS NULL
          OR coalesce(ev ->> 'registrada_em', '') !~ '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}:\d{2})$'
          OR (ev ->> 'registrada_em')::timestamptz > r.registrada_em
        )
    );
$function$;

CREATE OR REPLACE FUNCTION omega_private.omega_revisao_validar_delete()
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

  IF NOT omega_private.omega_pode_excluir_revisao() THEN
    RAISE EXCEPTION 'Somente o usuário Marcos pode excluir revisões.'
      USING ERRCODE = '42501';
  END IF;

  IF OLD.retorno_de IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.revisoes r WHERE r.retorno_de = OLD.id)
     OR EXISTS (SELECT 1 FROM public.ordens_servico o WHERE o.retorno_de = OLD.id)
     OR EXISTS (
       SELECT 1
       FROM public.ordens_servico o
       CROSS JOIN LATERAL jsonb_array_elements(
         CASE WHEN jsonb_typeof(coalesce(o.retornos, '[]'::jsonb)) = 'array'
              THEN coalesce(o.retornos, '[]'::jsonb) ELSE '[]'::jsonb END
       ) ev
       WHERE o.id = OLD.os_id
         AND ev ->> 'tipo' = 'reabertura'
         AND (
           OLD.registrada_em IS NULL
           OR coalesce(ev ->> 'registrada_em', '') !~ '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}:\d{2})$'
           OR (ev ->> 'registrada_em')::timestamptz > OLD.registrada_em
         )
     )
  THEN
    RAISE EXCEPTION 'Exclusão bloqueada: esta revisão faz parte de uma cadeia de reincidência. Preserve o histórico.'
      USING ERRCODE = '23503';
  END IF;

  RETURN OLD;
END;
$function$;
