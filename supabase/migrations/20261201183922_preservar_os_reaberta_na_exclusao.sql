-- Exclusão: uma OS que já foi reaberta mantém toda a sua cadeia como histórico.
-- Mesmo a revisão mais recente dessa OS não pode ser apagada isoladamente por Marcos.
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
       SELECT 1 FROM public.ordens_servico o
       WHERE o.id = OLD.os_id
         AND jsonb_typeof(coalesce(o.retornos, '[]'::jsonb)) = 'array'
         AND jsonb_array_length(coalesce(o.retornos, '[]'::jsonb)) > 0
     )
  THEN
    RAISE EXCEPTION 'Exclusão bloqueada: esta revisão pertence a uma cadeia de reincidência ou a uma OS reaberta. Preserve o histórico completo.'
      USING ERRCODE = '23503';
  END IF;

  RETURN OLD;
END;
$function$;
