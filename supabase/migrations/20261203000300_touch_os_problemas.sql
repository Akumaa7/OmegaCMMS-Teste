BEGIN;
CREATE OR REPLACE FUNCTION omega_private.omega_os_problemas_touch()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $function$
BEGIN
  NEW.atualizado_em := now();
  RETURN NEW;
END;
$function$;
DROP TRIGGER IF EXISTS omega_os_problemas_touch ON public.os_problemas;
CREATE TRIGGER omega_os_problemas_touch
BEFORE UPDATE ON public.os_problemas
FOR EACH ROW EXECUTE FUNCTION omega_private.omega_os_problemas_touch();

CREATE OR REPLACE FUNCTION omega_private.omega_os_problemas_recalcular()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, omega_private, pg_temp
SET row_security = off
AS $function$
DECLARE
  v_os_id uuid;
  v_total integer;
  v_finalizados integer;
  v_em_progresso integer;
  v_status text;
  v_data timestamptz;
  v_responsavel text;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_os_id := OLD.os_id;
  ELSE
    v_os_id := NEW.os_id;
  END IF;

  SELECT count(*),
         count(*) FILTER (WHERE status IN ('resolvido','nao_executado')),
         count(*) FILTER (WHERE status IN ('em_andamento','aguardando_peca')),
         max(resolvido_em),
         (array_agg(resolvido_por ORDER BY resolvido_em DESC)
           FILTER (WHERE resolvido_por IS NOT NULL))[1]
    INTO v_total, v_finalizados, v_em_progresso, v_data, v_responsavel
  FROM public.os_problemas
  WHERE os_id = v_os_id;

  IF v_total = 0 THEN
    v_status := 'aberta';
  ELSIF v_finalizados = v_total THEN
    v_status := 'resolvida';
  ELSIF v_finalizados > 0 THEN
    v_status := 'parcialmente_concluida';
  ELSIF v_em_progresso > 0 THEN
    v_status := 'em_andamento';
  ELSE
    v_status := 'aberta';
  END IF;

  UPDATE public.ordens_servico
  SET status = v_status,
      resolvida_em = CASE WHEN v_status = 'resolvida' THEN coalesce(v_data, now())::date ELSE NULL END,
      resolvida_em_hora = CASE WHEN v_status = 'resolvida' THEN coalesce(v_data, now()) ELSE NULL END,
      resolvida_por = CASE WHEN v_status = 'resolvida' THEN coalesce(v_responsavel, 'Equipe de manutenção') ELSE NULL END
  WHERE id = v_os_id;

  IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
  RETURN NEW;
END;
$function$;
REVOKE ALL ON FUNCTION omega_private.omega_os_problemas_recalcular() FROM PUBLIC, anon, authenticated;
COMMIT;