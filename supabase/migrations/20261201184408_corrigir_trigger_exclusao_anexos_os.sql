-- Corrige retorno do trigger de anexos: DELETE permitido em foto de OS
-- deve retornar OLD; RETURN NEW (NULL) cancelaria silenciosamente a exclusão.
CREATE OR REPLACE FUNCTION omega_private.omega_anexo_revisao_proteger()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
SET row_security = off
AS $function$
BEGIN
  IF coalesce(auth.jwt() ->> 'role', '') = 'service_role'
     OR omega_private.omega_pode_excluir_revisao()
  THEN
    IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
    RETURN NEW;
  END IF;

  IF TG_OP = 'DELETE' THEN
    IF OLD.revisao_id IS NOT NULL THEN
      RAISE EXCEPTION 'Somente Marcos pode remover anexos vinculados a revisões.'
        USING ERRCODE = '42501';
    END IF;
    RETURN OLD;
  END IF;

  IF NEW.revisao_id IS DISTINCT FROM OLD.revisao_id
     OR NEW.caminho IS DISTINCT FROM OLD.caminho
  THEN
    RAISE EXCEPTION 'Não é permitido alterar o vínculo ou o caminho de um anexo.'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$function$;
