-- Protege exclusividade de exclusão de revisões contra cascata por veículo
-- e preserva OS com revisão vinculada ou eventos de reabertura.
DROP POLICY IF EXISTS omega_usuarios_ativos ON public.veiculos;
DROP POLICY IF EXISTS omega_veiculos_leitura_ativos ON public.veiculos;
DROP POLICY IF EXISTS omega_veiculos_criar_ativos ON public.veiculos;
DROP POLICY IF EXISTS omega_veiculos_editar_ativos ON public.veiculos;
DROP POLICY IF EXISTS omega_veiculos_excluir_sem_historico_ou_marcos ON public.veiculos;

CREATE POLICY omega_veiculos_leitura_ativos
ON public.veiculos FOR SELECT TO authenticated
USING (omega_private.omega_usuario_ativo());

CREATE POLICY omega_veiculos_criar_ativos
ON public.veiculos FOR INSERT TO authenticated
WITH CHECK (omega_private.omega_usuario_ativo());

CREATE POLICY omega_veiculos_editar_ativos
ON public.veiculos FOR UPDATE TO authenticated
USING (omega_private.omega_usuario_ativo())
WITH CHECK (omega_private.omega_usuario_ativo());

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
          AND jsonb_typeof(coalesce(o.retornos, '[]'::jsonb)) = 'array'
          AND jsonb_array_length(coalesce(o.retornos, '[]'::jsonb)) > 0
      )
    )
  )
);

CREATE OR REPLACE FUNCTION omega_private.omega_os_validar_delete()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
SET row_security = off
AS $function$
BEGIN
  -- Exclusão em cascata de veículo: somente administrador (Marcos para veículo
  -- com revisões/retornos) pode remover o conjunto histórico.
  IF pg_trigger_depth() > 1
     AND coalesce(auth.jwt() ->> 'role', '') = 'authenticated'
     AND omega_private.omega_pode_gerenciar_usuarios()
  THEN
    RETURN OLD;
  END IF;

  IF coalesce(auth.jwt() ->> 'role', '') = 'service_role' THEN
    RETURN OLD;
  END IF;

  IF EXISTS (SELECT 1 FROM public.revisoes r WHERE r.os_id = OLD.id) THEN
    RAISE EXCEPTION 'Esta OS está vinculada a uma revisão. Exclua a OS não é permitido; preserve o histórico da revisão.'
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

DROP TRIGGER IF EXISTS omega_os_validar_delete ON public.ordens_servico;
CREATE TRIGGER omega_os_validar_delete
BEFORE DELETE ON public.ordens_servico
FOR EACH ROW EXECUTE FUNCTION omega_private.omega_os_validar_delete();

REVOKE ALL ON FUNCTION omega_private.omega_os_validar_delete() FROM PUBLIC, anon, authenticated;
