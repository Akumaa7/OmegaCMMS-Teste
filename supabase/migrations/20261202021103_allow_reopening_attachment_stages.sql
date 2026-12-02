-- Permite anexos das etapas de abertura, resposta e eventos de reabertura da OS.
-- O identificador do evento é UUID, preservando o vínculo individual de cada foto.
ALTER TABLE public.anexos
  DROP CONSTRAINT IF EXISTS anexos_etapa_check;

ALTER TABLE public.anexos
  ADD CONSTRAINT anexos_etapa_check
  CHECK (
    etapa IN ('abertura', 'resposta')
    OR etapa ~ '^reabertura:[0-9a-fA-F-]{36}$'
  );
