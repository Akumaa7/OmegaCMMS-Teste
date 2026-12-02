-- Evita duas políticas permissivas concorrentes para SELECT em public.mecanicos.
-- A leitura continua disponível a todo usuário ativo; escrita segue exclusiva do administrador.
DROP POLICY IF EXISTS omega_mecanicos_administra ON public.mecanicos;

CREATE POLICY omega_mecanicos_administra_insert
ON public.mecanicos FOR INSERT TO authenticated
WITH CHECK (omega_private.omega_pode_gerenciar_usuarios());

CREATE POLICY omega_mecanicos_administra_update
ON public.mecanicos FOR UPDATE TO authenticated
USING (omega_private.omega_pode_gerenciar_usuarios())
WITH CHECK (omega_private.omega_pode_gerenciar_usuarios());

CREATE POLICY omega_mecanicos_administra_delete
ON public.mecanicos FOR DELETE TO authenticated
USING (omega_private.omega_pode_gerenciar_usuarios());
