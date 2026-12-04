-- OmegaCMMS Teste: edição de problemas, peças aguardadas e comentários
-- Migração aditiva: não remove nem reescreve dados existentes.
BEGIN;

ALTER TABLE public.os_problemas
  ADD COLUMN IF NOT EXISTS peca_aguardada text,
  ADD COLUMN IF NOT EXISTS observacao_peca text;

CREATE TABLE IF NOT EXISTS public.os_problema_comentarios (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  problema_id uuid NOT NULL REFERENCES public.os_problemas(id) ON DELETE CASCADE,
  conteudo text NOT NULL CHECK (length(btrim(conteudo)) BETWEEN 1 AND 3000),
  criado_por uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  autor_nome text NOT NULL DEFAULT 'Equipe de manutenção',
  criado_em timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS os_problema_comentarios_problema_data_idx
  ON public.os_problema_comentarios (problema_id, criado_em);

ALTER TABLE public.os_problema_comentarios ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS omega_os_problema_comentarios_leitura_ativos
  ON public.os_problema_comentarios;
CREATE POLICY omega_os_problema_comentarios_leitura_ativos
  ON public.os_problema_comentarios
  FOR SELECT TO authenticated
  USING (omega_private.omega_usuario_ativo());

DROP POLICY IF EXISTS omega_os_problema_comentarios_inserir_ativos
  ON public.os_problema_comentarios;
CREATE POLICY omega_os_problema_comentarios_inserir_ativos
  ON public.os_problema_comentarios
  FOR INSERT TO authenticated
  WITH CHECK (
    omega_private.omega_usuario_ativo()
    AND criado_por = (SELECT auth.uid())
    AND EXISTS (
      SELECT 1 FROM public.os_problemas p
      WHERE p.id = problema_id
    )
  );

GRANT SELECT, INSERT ON public.os_problema_comentarios TO authenticated;

COMMIT;