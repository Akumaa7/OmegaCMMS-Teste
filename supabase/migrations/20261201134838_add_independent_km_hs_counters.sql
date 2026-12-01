-- Contadores independentes de quilometragem (KM) e horímetro (HS).
-- Campos opcionais: cada equipamento pode usar KM, HS, ambos ou nenhum.
-- Não preenche leituras antigas nem altera registros existentes.
-- Já aplicada no Supabase OmegaCMMS-Teste (versão 20261201134838).

ALTER TABLE public.veiculos
  ADD COLUMN IF NOT EXISTS hs numeric,
  ADD COLUMN IF NOT EXISTS prox_hs numeric;

ALTER TABLE public.ordens_servico
  ADD COLUMN IF NOT EXISTS hs numeric;

ALTER TABLE public.revisoes
  ADD COLUMN IF NOT EXISTS hs numeric,
  ADD COLUMN IF NOT EXISTS prox_hs numeric;
