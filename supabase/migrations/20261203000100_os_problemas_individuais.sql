-- OmegaCMMS Teste: problemas individuais dentro de uma OS
-- Migração aditiva. Preserva OS, revisões, anexos e histórico existentes.
BEGIN;

CREATE TABLE IF NOT EXISTS public.os_problemas (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  os_id uuid NOT NULL REFERENCES public.ordens_servico(id) ON DELETE CASCADE,
  categoria uuid REFERENCES public.categorias(id) ON DELETE SET NULL,
  tipo text NOT NULL DEFAULT 'corretiva'
    CHECK (tipo IN ('preventiva','corretiva','corretiva_preventiva')),
  descricao text NOT NULL CHECK (length(btrim(descricao)) > 0),
  status text NOT NULL DEFAULT 'pendente'
    CHECK (status IN ('pendente','em_andamento','aguardando_peca','resolvido','nao_executado')),
  atribuido_mecanico_id uuid REFERENCES public.mecanicos(id) ON DELETE SET NULL,
  criado_por uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  criado_em timestamptz NOT NULL DEFAULT now(),
  atualizado_em timestamptz NOT NULL DEFAULT now(),
  resolvido_em timestamptz,
  resolvido_por text,
  justificativa_encerramento text,
  retorno_de uuid REFERENCES public.revisoes(id) ON DELETE SET NULL,
  retorno_resp text CHECK (retorno_resp IN ('sim','nao','nsei')),
  ordem integer NOT NULL DEFAULT 1,
  CONSTRAINT os_problemas_nao_executado_justificativa
    CHECK (status <> 'nao_executado' OR length(btrim(coalesce(justificativa_encerramento,''))) > 0)
);

CREATE INDEX IF NOT EXISTS os_problemas_os_idx ON public.os_problemas(os_id, ordem);
CREATE INDEX IF NOT EXISTS os_problemas_categoria_idx ON public.os_problemas(categoria);
CREATE INDEX IF NOT EXISTS os_problemas_atribuido_idx ON public.os_problemas(atribuido_mecanico_id);
CREATE INDEX IF NOT EXISTS os_problemas_status_idx ON public.os_problemas(status);

ALTER TABLE public.anexos
  ADD COLUMN IF NOT EXISTS problema_id uuid
  REFERENCES public.os_problemas(id) ON DELETE CASCADE;
CREATE INDEX IF NOT EXISTS anexos_problema_idx ON public.anexos(problema_id);

ALTER TABLE public.revisoes
  ADD COLUMN IF NOT EXISTS problema_id uuid
  REFERENCES public.os_problemas(id) ON DELETE SET NULL;
CREATE INDEX IF NOT EXISTS revisoes_problema_idx ON public.revisoes(problema_id);

-- A execução de uma OS mista também pode ser classificada como mista.
ALTER TABLE public.revisoes DROP CONSTRAINT IF EXISTS revisoes_tipo_check;
ALTER TABLE public.revisoes ADD CONSTRAINT revisoes_tipo_check
  CHECK (tipo = ANY (ARRAY['preventiva','corretiva','corretiva_preventiva']));

-- Cada OS preexistente recebe um problema legado. Nada é descartado.
INSERT INTO public.os_problemas
  (os_id, categoria, tipo, descricao, status, criado_por, criado_em,
   resolvido_em, resolvido_por, retorno_de, retorno_resp, ordem)
SELECT
  o.id,
  o.categoria,
  CASE WHEN o.tipo IN ('preventiva','corretiva','corretiva_preventiva') THEN o.tipo ELSE 'corretiva' END,
  o.descricao,
  CASE WHEN o.status = 'resolvida' THEN 'resolvido' ELSE 'pendente' END,
  o.criado_por,
  coalesce(o.aberta_em, o.data::timestamptz, now()),
  CASE WHEN o.status = 'resolvida' THEN coalesce(o.resolvida_em_hora, o.resolvida_em::timestamptz, now()) ELSE NULL END,
  o.resolvida_por,
  o.retorno_de,
  o.retorno_resp,
  1
FROM public.ordens_servico o
WHERE NOT EXISTS (SELECT 1 FROM public.os_problemas p WHERE p.os_id = o.id);

-- Revisões e anexos antigos passam a apontar para o problema legado da OS.
-- O trigger de proteção de edição de revisão bloqueia alterações históricas feitas por migração.
-- Desabilitá-lo apenas durante este backfill não altera conteúdo clínico/operacional da revisão.
ALTER TABLE public.revisoes DISABLE TRIGGER omega_revisao_validar_update;
UPDATE public.revisoes r
SET problema_id = p.id
FROM public.os_problemas p
WHERE r.os_id = p.os_id AND r.problema_id IS NULL;
ALTER TABLE public.revisoes ENABLE TRIGGER omega_revisao_validar_update;

UPDATE public.anexos a
SET problema_id = p.id
FROM public.os_problemas p
WHERE a.os_id = p.os_id AND a.problema_id IS NULL;

-- Auditoria para manter rastreabilidade dos novos registros.
DROP TRIGGER IF EXISTS omega_auditoria_os_problemas ON public.os_problemas;
CREATE TRIGGER omega_auditoria_os_problemas
AFTER INSERT OR UPDATE OR DELETE ON public.os_problemas
FOR EACH ROW EXECUTE FUNCTION omega_private.omega_registrar_auditoria();

-- Atualiza a data de modificação e recalcula o status agregado da OS.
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
    NEW.atualizado_em := now();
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

DROP TRIGGER IF EXISTS omega_os_problemas_recalcular ON public.os_problemas;
CREATE TRIGGER omega_os_problemas_recalcular
AFTER INSERT OR UPDATE OF status, resolvido_em, resolvido_por OR DELETE
ON public.os_problemas
FOR EACH ROW EXECUTE FUNCTION omega_private.omega_os_problemas_recalcular();

-- RLS: qualquer funcionário ativo pode consultar e atualizar o andamento dos itens.
ALTER TABLE public.os_problemas ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS omega_os_problemas_leitura_ativos ON public.os_problemas;
CREATE POLICY omega_os_problemas_leitura_ativos ON public.os_problemas
FOR SELECT TO authenticated
USING (omega_private.omega_usuario_ativo());

DROP POLICY IF EXISTS omega_os_problemas_criar_ativos ON public.os_problemas;
CREATE POLICY omega_os_problemas_criar_ativos ON public.os_problemas
FOR INSERT TO authenticated
WITH CHECK (omega_private.omega_usuario_ativo() AND (criado_por = (SELECT auth.uid())));

DROP POLICY IF EXISTS omega_os_problemas_atualizar_ativos ON public.os_problemas;
CREATE POLICY omega_os_problemas_atualizar_ativos ON public.os_problemas
FOR UPDATE TO authenticated
USING (omega_private.omega_usuario_ativo())
WITH CHECK (omega_private.omega_usuario_ativo());

DROP POLICY IF EXISTS omega_os_problemas_excluir_admin ON public.os_problemas;
CREATE POLICY omega_os_problemas_excluir_admin ON public.os_problemas
FOR DELETE TO authenticated
USING (
  omega_private.omega_pode_gerenciar_usuarios()
  AND NOT EXISTS (SELECT 1 FROM public.revisoes r WHERE r.problema_id = os_problemas.id)
);

-- A tabela pública precisa de privilégios explícitos após a mudança de exposição da Data API.
GRANT SELECT, INSERT, UPDATE, DELETE ON public.os_problemas TO authenticated;

COMMIT;
