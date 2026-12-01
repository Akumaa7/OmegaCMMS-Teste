-- Mantém os contadores previstos no veículo coerentes com a revisão editada.
-- Só atualiza cada campo se o valor do veículo ainda for exatamente o valor
-- anteriormente registrado nesta revisão; previsões alteradas depois são preservadas.
CREATE OR REPLACE FUNCTION omega_private.omega_revisao_sincronizar_previsao_veiculo()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
SET row_security = off
AS $function$
BEGIN
  IF NEW.prox_km IS DISTINCT FROM OLD.prox_km
     OR NEW.prox_hs IS DISTINCT FROM OLD.prox_hs
     OR NEW.prox_data IS DISTINCT FROM OLD.prox_data
  THEN
    UPDATE public.veiculos v
    SET prox_km = CASE
          WHEN v.prox_km IS NOT DISTINCT FROM OLD.prox_km THEN NEW.prox_km
          ELSE v.prox_km END,
        prox_hs = CASE
          WHEN v.prox_hs IS NOT DISTINCT FROM OLD.prox_hs THEN NEW.prox_hs
          ELSE v.prox_hs END,
        prox_data = CASE
          WHEN v.prox_data IS NOT DISTINCT FROM OLD.prox_data THEN NEW.prox_data
          ELSE v.prox_data END
    WHERE v.id = OLD.veiculo_id
      AND (
        (v.prox_km IS NOT DISTINCT FROM OLD.prox_km AND NEW.prox_km IS DISTINCT FROM OLD.prox_km)
        OR (v.prox_hs IS NOT DISTINCT FROM OLD.prox_hs AND NEW.prox_hs IS DISTINCT FROM OLD.prox_hs)
        OR (v.prox_data IS NOT DISTINCT FROM OLD.prox_data AND NEW.prox_data IS DISTINCT FROM OLD.prox_data)
      );
  END IF;
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS omega_revisao_sincronizar_previsao_veiculo ON public.revisoes;
CREATE TRIGGER omega_revisao_sincronizar_previsao_veiculo
AFTER UPDATE ON public.revisoes
FOR EACH ROW EXECUTE FUNCTION omega_private.omega_revisao_sincronizar_previsao_veiculo();

REVOKE ALL ON FUNCTION omega_private.omega_revisao_sincronizar_previsao_veiculo() FROM PUBLIC, anon, authenticated;
