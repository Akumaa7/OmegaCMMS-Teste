BEGIN;
CREATE INDEX IF NOT EXISTS os_problemas_criado_por_idx ON public.os_problemas(criado_por);
CREATE INDEX IF NOT EXISTS os_problemas_retorno_de_idx ON public.os_problemas(retorno_de);
COMMIT;