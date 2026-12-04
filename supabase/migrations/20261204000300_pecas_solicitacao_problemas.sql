ALTER TABLE public.os_problemas
  ADD COLUMN IF NOT EXISTS pecas_solicitadas jsonb NOT NULL DEFAULT '[]'::jsonb;

ALTER TABLE public.os_problemas
  ADD COLUMN IF NOT EXISTS observacao_solicitacao text;
