-- Número sequencial permanente para identificação e busca das ordens de serviço.
CREATE SEQUENCE IF NOT EXISTS public.ordens_servico_numero_seq;
ALTER TABLE public.ordens_servico ADD COLUMN IF NOT EXISTS numero bigint;
WITH numeradas AS (
  SELECT id, row_number() OVER (ORDER BY COALESCE(aberta_em, data::timestamptz), id) AS n
  FROM public.ordens_servico
  WHERE numero IS NULL
)
UPDATE public.ordens_servico o SET numero = n.n FROM numeradas n WHERE o.id = n.id;
SELECT setval(
  'public.ordens_servico_numero_seq',
  COALESCE((SELECT MAX(numero) FROM public.ordens_servico), 1),
  EXISTS (SELECT 1 FROM public.ordens_servico WHERE numero IS NOT NULL)
);
ALTER TABLE public.ordens_servico ALTER COLUMN numero SET DEFAULT nextval('public.ordens_servico_numero_seq');
ALTER TABLE public.ordens_servico ALTER COLUMN numero SET NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS ordens_servico_numero_uidx ON public.ordens_servico(numero);
