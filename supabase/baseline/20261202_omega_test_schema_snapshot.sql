-- OMEGACMMS TESTE — SNAPSHOT DE ESTRUTURA (2026-12-02)
-- Referência para reconstrução controlada. NÃO executar diretamente nem em produção.
-- Não inclui dados, usuários Auth, valores do Vault, objetos Storage ou Edge Functions.
-- Depende dos esquemas/serviços gerenciados pelo Supabase: auth, storage, vault e extensions.
-- Validar e adaptar em projeto/branch descartável antes de qualquer uso operacional.

BEGIN;
SET LOCAL search_path = public, extensions;

CREATE SCHEMA IF NOT EXISTS omega_private;

-- Tabelas (sem FKs nesta etapa)
CREATE TABLE omega_private.pg_net_http_response_archive (
  id bigint NOT NULL,
  status_code integer,
  content_type text,
  headers jsonb,
  content text,
  timed_out boolean,
  error_msg text,
  created timestamp with time zone NOT NULL,
  archived_at timestamp with time zone DEFAULT clock_timestamp() NOT NULL
);

CREATE TABLE public.anexos (
  id uuid NOT NULL,
  os_id uuid,
  revisao_id uuid,
  etapa text DEFAULT 'abertura'::text NOT NULL,
  caminho text NOT NULL,
  legenda text,
  criado_em timestamp with time zone DEFAULT now()
);

CREATE TABLE public.categorias (
  id uuid NOT NULL,
  nome text NOT NULL,
  palavras text,
  cor text DEFAULT '#5f6b7a'::text NOT NULL
);

CREATE TABLE public.mecanicos (
  id uuid NOT NULL,
  nome text NOT NULL
);

CREATE TABLE public.omega_acessos (
  user_id uuid NOT NULL,
  mecanico_id uuid,
  usuario text NOT NULL,
  pode_gerenciar_usuarios boolean DEFAULT false NOT NULL,
  ativo boolean DEFAULT true NOT NULL,
  criado_em timestamp with time zone DEFAULT now() NOT NULL,
  tipo_perfil text DEFAULT 'mecanico'::text NOT NULL
);

CREATE TABLE public.omega_auditoria (
  id bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  tabela text NOT NULL,
  registro_id text,
  operacao text NOT NULL,
  ator_id uuid,
  ator_usuario text,
  ator_nome text,
  dados_anteriores jsonb,
  dados_novos jsonb,
  criado_em timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.omega_motoristas_config (
  singleton boolean DEFAULT true NOT NULL,
  user_id uuid,
  senha_expira_em timestamp with time zone,
  atualizado_em timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.ordens_servico (
  id uuid NOT NULL,
  veiculo_id uuid NOT NULL,
  descricao text NOT NULL,
  prioridade text DEFAULT 'normal'::text,
  solicitante text,
  data date NOT NULL,
  status text DEFAULT 'aberta'::text,
  resolvida_em date,
  resolvida_por text,
  categoria uuid,
  retorno_de uuid,
  retorno_resp text,
  criado_por uuid,
  aberta_em timestamp with time zone,
  resolvida_em_hora timestamp with time zone,
  retornos jsonb DEFAULT '[]'::jsonb NOT NULL,
  km integer,
  hs numeric(12,1)
);

CREATE TABLE public.revisoes (
  id uuid NOT NULL,
  veiculo_id uuid NOT NULL,
  data date NOT NULL,
  tipo text NOT NULL,
  km integer,
  descricao text NOT NULL,
  pecas text,
  custo numeric(10,2) DEFAULT 0,
  prox_km integer,
  prox_data date,
  mecanico_nome text NOT NULL,
  categoria uuid,
  os_id uuid,
  retorno_de uuid,
  retorno_resp text,
  causa_raiz text,
  registrada_em timestamp with time zone DEFAULT now(),
  hs numeric(12,1),
  prox_hs numeric(12,1)
);

CREATE TABLE public.veiculos (
  id uuid NOT NULL,
  placa text NOT NULL,
  chassi text,
  marca text NOT NULL,
  modelo text NOT NULL,
  ano integer,
  cor text,
  km integer DEFAULT 0,
  setor text,
  prox_km integer,
  prox_data date,
  hs numeric(12,1),
  prox_hs numeric(12,1)
);

-- Constraints que não dependem de outras tabelas
ALTER TABLE omega_private.pg_net_http_response_archive ADD CONSTRAINT pg_net_http_response_archive_pkey PRIMARY KEY (id, created);
ALTER TABLE public.anexos ADD CONSTRAINT anexos_etapa_check CHECK ((etapa = ANY (ARRAY['abertura'::text, 'resposta'::text])) OR etapa ~ '^reabertura:[0-9a-fA-F-]{36}$'::text);
ALTER TABLE public.anexos ADD CONSTRAINT anexos_pkey PRIMARY KEY (id);
ALTER TABLE public.categorias ADD CONSTRAINT categorias_pkey PRIMARY KEY (id);
ALTER TABLE public.mecanicos ADD CONSTRAINT mecanicos_pkey PRIMARY KEY (id);
ALTER TABLE public.omega_acessos ADD CONSTRAINT omega_acessos_mecanico_id_key UNIQUE (mecanico_id);
ALTER TABLE public.omega_acessos ADD CONSTRAINT omega_acessos_perfil_vinculo_check CHECK (tipo_perfil = 'motorista'::text AND mecanico_id IS NULL OR (tipo_perfil = ANY (ARRAY['mecanico'::text, 'administrador'::text])) AND mecanico_id IS NOT NULL);
ALTER TABLE public.omega_acessos ADD CONSTRAINT omega_acessos_pkey PRIMARY KEY (user_id);
ALTER TABLE public.omega_acessos ADD CONSTRAINT omega_acessos_tipo_perfil_check CHECK (tipo_perfil = ANY (ARRAY['mecanico'::text, 'administrador'::text, 'motorista'::text]));
ALTER TABLE public.omega_acessos ADD CONSTRAINT omega_acessos_usuario_formato CHECK (usuario = lower(btrim(usuario)) AND usuario ~ '^[a-z0-9][a-z0-9._-]{2,29}$'::text);
ALTER TABLE public.omega_acessos ADD CONSTRAINT omega_acessos_usuario_key UNIQUE (usuario);
ALTER TABLE public.omega_acessos ADD CONSTRAINT omega_acessos_usuario_minimo CHECK (char_length(usuario) >= 3 AND char_length(usuario) <= 30);
ALTER TABLE public.omega_auditoria ADD CONSTRAINT omega_auditoria_operacao_check CHECK (operacao = ANY (ARRAY['INSERT'::text, 'UPDATE'::text, 'DELETE'::text]));
ALTER TABLE public.omega_auditoria ADD CONSTRAINT omega_auditoria_pkey PRIMARY KEY (id);
ALTER TABLE public.omega_motoristas_config ADD CONSTRAINT omega_motoristas_config_pkey PRIMARY KEY (singleton);
ALTER TABLE public.omega_motoristas_config ADD CONSTRAINT omega_motoristas_config_singleton_check CHECK (singleton);
ALTER TABLE public.ordens_servico ADD CONSTRAINT ordens_servico_hs_nonnegative CHECK (hs IS NULL OR hs >= 0::numeric);
ALTER TABLE public.ordens_servico ADD CONSTRAINT ordens_servico_km_nonnegative CHECK (km IS NULL OR km >= 0);
ALTER TABLE public.ordens_servico ADD CONSTRAINT ordens_servico_pkey PRIMARY KEY (id);
ALTER TABLE public.ordens_servico ADD CONSTRAINT ordens_servico_retorno_resp_check CHECK (retorno_resp = ANY (ARRAY['sim'::text, 'nao'::text, 'nsei'::text]));
ALTER TABLE public.revisoes ADD CONSTRAINT revisoes_hs_nonnegative CHECK (hs IS NULL OR hs >= 0::numeric);
ALTER TABLE public.revisoes ADD CONSTRAINT revisoes_pkey PRIMARY KEY (id);
ALTER TABLE public.revisoes ADD CONSTRAINT revisoes_prox_hs_nonnegative CHECK (prox_hs IS NULL OR prox_hs >= 0::numeric);
ALTER TABLE public.revisoes ADD CONSTRAINT revisoes_retorno_resp_check CHECK (retorno_resp = ANY (ARRAY['sim'::text, 'nao'::text, 'nsei'::text]));
ALTER TABLE public.revisoes ADD CONSTRAINT revisoes_tipo_check CHECK (tipo = ANY (ARRAY['preventiva'::text, 'corretiva'::text]));
ALTER TABLE public.veiculos ADD CONSTRAINT veiculos_chassi_key UNIQUE (chassi);
ALTER TABLE public.veiculos ADD CONSTRAINT veiculos_hs_nonnegative CHECK (hs IS NULL OR hs >= 0::numeric);
ALTER TABLE public.veiculos ADD CONSTRAINT veiculos_pkey PRIMARY KEY (id);
ALTER TABLE public.veiculos ADD CONSTRAINT veiculos_placa_key UNIQUE (placa);
ALTER TABLE public.veiculos ADD CONSTRAINT veiculos_prox_hs_nonnegative CHECK (prox_hs IS NULL OR prox_hs >= 0::numeric);

-- FKs somente depois de todas as tabelas existirem
ALTER TABLE public.anexos ADD CONSTRAINT anexos_os_id_fkey FOREIGN KEY (os_id) REFERENCES ordens_servico(id) ON DELETE CASCADE;
ALTER TABLE public.anexos ADD CONSTRAINT anexos_revisao_id_fkey FOREIGN KEY (revisao_id) REFERENCES revisoes(id) ON DELETE CASCADE;
ALTER TABLE public.omega_acessos ADD CONSTRAINT omega_acessos_mecanico_id_fkey FOREIGN KEY (mecanico_id) REFERENCES mecanicos(id) ON DELETE RESTRICT;
ALTER TABLE public.omega_acessos ADD CONSTRAINT omega_acessos_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE RESTRICT;
ALTER TABLE public.omega_motoristas_config ADD CONSTRAINT omega_motoristas_config_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.ordens_servico ADD CONSTRAINT ordens_servico_criado_por_fkey FOREIGN KEY (criado_por) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.ordens_servico ADD CONSTRAINT ordens_servico_retorno_de_fkey FOREIGN KEY (retorno_de) REFERENCES revisoes(id) ON DELETE SET NULL;
ALTER TABLE public.ordens_servico ADD CONSTRAINT ordens_servico_veiculo_id_fkey FOREIGN KEY (veiculo_id) REFERENCES veiculos(id) ON DELETE CASCADE;
ALTER TABLE public.revisoes ADD CONSTRAINT revisoes_os_id_fkey FOREIGN KEY (os_id) REFERENCES ordens_servico(id) ON DELETE SET NULL;
ALTER TABLE public.revisoes ADD CONSTRAINT revisoes_retorno_de_fkey FOREIGN KEY (retorno_de) REFERENCES revisoes(id) ON DELETE SET NULL;
ALTER TABLE public.revisoes ADD CONSTRAINT revisoes_veiculo_id_fkey FOREIGN KEY (veiculo_id) REFERENCES veiculos(id) ON DELETE CASCADE;

-- Índices não pertencentes a PK/UNIQUE
CREATE INDEX anexos_os_idx ON public.anexos USING btree (os_id);
CREATE INDEX anexos_revisao_idx ON public.anexos USING btree (revisao_id);
CREATE INDEX omega_auditoria_criado_em_idx ON public.omega_auditoria USING btree (criado_em DESC);
CREATE INDEX omega_auditoria_registro_idx ON public.omega_auditoria USING btree (tabela, registro_id, criado_em DESC);
CREATE INDEX omega_motoristas_config_user_id_idx ON public.omega_motoristas_config USING btree (user_id);
CREATE INDEX ordens_servico_criado_por_idx ON public.ordens_servico USING btree (criado_por);
CREATE INDEX ordens_servico_retorno_de_idx ON public.ordens_servico USING btree (retorno_de);
CREATE INDEX os_vei_cat_idx ON public.ordens_servico USING btree (veiculo_id, categoria);
CREATE INDEX os_veiculo_idx ON public.ordens_servico USING btree (veiculo_id, status);
CREATE INDEX revisoes_os_idx ON public.revisoes USING btree (os_id);
CREATE INDEX revisoes_retorno_de_idx ON public.revisoes USING btree (retorno_de);
CREATE INDEX revisoes_vei_cat_idx ON public.revisoes USING btree (veiculo_id, categoria);
CREATE INDEX revisoes_veiculo_idx ON public.revisoes USING btree (veiculo_id, data DESC);

-- Funções do aplicativo
SET LOCAL check_function_bodies = off;
CREATE OR REPLACE FUNCTION omega_private.omega_anexo_revisao_proteger()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
BEGIN
  IF coalesce(auth.jwt() ->> 'role', '') = 'service_role'
     OR omega_private.omega_pode_excluir_revisao()
  THEN
    IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
    RETURN NEW;
  END IF;

  IF TG_OP = 'DELETE' THEN
    IF OLD.revisao_id IS NOT NULL THEN
      RAISE EXCEPTION 'Somente Marcos pode remover anexos vinculados a revisões.'
        USING ERRCODE = '42501';
    END IF;
    RETURN OLD;
  END IF;

  IF NEW.revisao_id IS DISTINCT FROM OLD.revisao_id
     OR NEW.caminho IS DISTINCT FROM OLD.caminho
  THEN
    RAISE EXCEPTION 'Não é permitido alterar o vínculo ou o caminho de um anexo.'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_os_definir_criador()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF TG_OP = 'INSERT' THEN
    NEW.criado_por := auth.uid();
  ELSE
    NEW.criado_por := OLD.criado_por;
  END IF;
  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_os_validar_delete()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
BEGIN
  IF pg_trigger_depth() > 1
     AND coalesce(auth.jwt() ->> 'role', '') = 'authenticated'
     AND omega_private.omega_pode_gerenciar_usuarios()
  THEN
    RETURN OLD;
  END IF;

  IF coalesce(auth.jwt() ->> 'role', '') = 'service_role' THEN
    RETURN OLD;
  END IF;

  IF OLD.retorno_de IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.revisoes r WHERE r.os_id = OLD.id)
     OR EXISTS (
       SELECT 1 FROM public.anexos a
       WHERE a.os_id = OLD.id AND a.revisao_id IS NOT NULL
     )
  THEN
    RAISE EXCEPTION 'Esta OS possui vínculo com revisão ou anexo de revisão. Preserve o histórico.'
      USING ERRCODE = '23503';
  END IF;

  IF jsonb_typeof(coalesce(OLD.retornos, '[]'::jsonb)) = 'array'
     AND jsonb_array_length(coalesce(OLD.retornos, '[]'::jsonb)) > 0
  THEN
    RAISE EXCEPTION 'Esta OS possui eventos de reabertura. Preserve o histórico de reincidência.'
      USING ERRCODE = '23503';
  END IF;

  RETURN OLD;
END;
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_pode_excluir_revisao()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.omega_acessos oa
    WHERE oa.user_id = auth.uid()
      AND oa.ativo IS TRUE
      AND oa.tipo_perfil <> 'motorista'
      AND lower(oa.usuario) = 'marcos'
  );
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_pode_gerenciar_usuarios()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.omega_acessos oa
    WHERE oa.user_id = auth.uid()
      AND oa.ativo IS TRUE
      AND oa.tipo_perfil <> 'motorista'
      AND oa.pode_gerenciar_usuarios IS TRUE
  );
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_registrar_auditoria()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
DECLARE
  v_ator_usuario text;
  v_ator_nome text;
  v_registro jsonb;
  v_anterior jsonb := NULL;
  v_novo jsonb := NULL;
  v_registro_id text;
BEGIN
  IF TG_OP = 'DELETE' THEN
    v_anterior := to_jsonb(OLD);
    v_registro := v_anterior;
  ELSIF TG_OP = 'UPDATE' THEN
    v_anterior := to_jsonb(OLD);
    v_novo := to_jsonb(NEW);
    v_registro := v_novo;
  ELSE
    v_novo := to_jsonb(NEW);
    v_registro := v_novo;
  END IF;

  v_registro_id := v_registro ->> 'id';

  -- Escritas via service_role não carregam auth.uid(). A Edge Function registra
  -- essas ações explicitamente com o ator validado; não gravar ator vazio.
  IF auth.uid() IS NULL THEN
    IF TG_OP = 'DELETE' THEN RETURN OLD; END IF;
    RETURN NEW;
  END IF;

  SELECT oa.usuario, m.nome
    INTO v_ator_usuario, v_ator_nome
  FROM public.omega_acessos oa
  LEFT JOIN public.mecanicos m
    ON m.id = oa.mecanico_id
  WHERE oa.user_id = auth.uid()
    AND oa.ativo IS TRUE;

  INSERT INTO public.omega_auditoria (
    tabela,
    registro_id,
    operacao,
    ator_id,
    ator_usuario,
    ator_nome,
    dados_anteriores,
    dados_novos
  )
  VALUES (
    TG_TABLE_NAME,
    v_registro_id,
    TG_OP,
    auth.uid(),
    v_ator_usuario,
    v_ator_nome,
    v_anterior,
    v_novo
  );

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  END IF;

  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_revisao_definir_horario()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  NEW.registrada_em := now();
  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_revisao_pode_editar(p_revisao_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
  SELECT CASE
    WHEN NOT omega_private.omega_usuario_ativo() THEN false
    WHEN omega_private.omega_pode_gerenciar_usuarios() THEN true
    ELSE EXISTS (
      SELECT 1
      FROM public.revisoes r
      WHERE r.id = p_revisao_id
        AND r.registrada_em IS NOT NULL
        AND r.registrada_em <= now()
        AND r.registrada_em >= now() - interval '24 hours'
        AND NOT omega_private.omega_revisao_tem_reincidencia(r.id)
    )
  END;
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_revisao_sincronizar_previsao_veiculo()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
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
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_revisao_tem_reincidencia(p_revisao_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
  SELECT
    EXISTS (
      SELECT 1 FROM public.revisoes r
      WHERE r.id = p_revisao_id AND r.retorno_de IS NOT NULL
    )
    OR EXISTS (
      SELECT 1 FROM public.revisoes r
      WHERE r.retorno_de = p_revisao_id
    )
    OR EXISTS (
      SELECT 1 FROM public.ordens_servico o
      WHERE o.retorno_de = p_revisao_id
    )
    OR EXISTS (
      SELECT 1
      FROM public.revisoes r
      JOIN public.ordens_servico o ON o.id = r.os_id
      CROSS JOIN LATERAL jsonb_array_elements(
        CASE WHEN jsonb_typeof(coalesce(o.retornos, '[]'::jsonb)) = 'array'
             THEN coalesce(o.retornos, '[]'::jsonb) ELSE '[]'::jsonb END
      ) ev
      WHERE r.id = p_revisao_id
        AND ev ->> 'tipo' = 'reabertura'
        AND (
          r.registrada_em IS NULL
          OR coalesce(ev ->> 'registrada_em', '') !~ '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}:\d{2})$'
          OR (ev ->> 'registrada_em')::timestamptz > r.registrada_em
        )
    );
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_revisao_validar_delete()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
BEGIN
  IF pg_trigger_depth() > 1
     AND coalesce(auth.jwt() ->> 'role', '') = 'authenticated'
     AND omega_private.omega_pode_gerenciar_usuarios()
  THEN
    RETURN OLD;
  END IF;

  IF coalesce(auth.jwt() ->> 'role', '') = 'service_role' THEN
    RETURN OLD;
  END IF;

  IF NOT omega_private.omega_pode_excluir_revisao() THEN
    RAISE EXCEPTION 'Somente o usuário Marcos pode excluir revisões.'
      USING ERRCODE = '42501';
  END IF;

  IF OLD.retorno_de IS NOT NULL
     OR EXISTS (SELECT 1 FROM public.revisoes r WHERE r.retorno_de = OLD.id)
     OR EXISTS (SELECT 1 FROM public.ordens_servico o WHERE o.retorno_de = OLD.id)
     OR EXISTS (
       SELECT 1 FROM public.ordens_servico o
       WHERE o.id = OLD.os_id
         AND jsonb_typeof(coalesce(o.retornos, '[]'::jsonb)) = 'array'
         AND jsonb_array_length(coalesce(o.retornos, '[]'::jsonb)) > 0
     )
  THEN
    RAISE EXCEPTION 'Exclusão bloqueada: esta revisão pertence a uma cadeia de reincidência ou a uma OS reaberta. Preserve o histórico completo.'
      USING ERRCODE = '23503';
  END IF;

  RETURN OLD;
END;
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_revisao_validar_update()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
BEGIN
  IF coalesce(auth.jwt() ->> 'role', '') = 'service_role' THEN
    RETURN NEW;
  END IF;

  IF NOT omega_private.omega_usuario_ativo() THEN
    RAISE EXCEPTION 'Usuário sem acesso ativo para editar revisões.'
      USING ERRCODE = '42501';
  END IF;

  -- Vínculos e autoria temporal são imutáveis para todos os perfis.
  -- A edição administrativa é ampla sobre os dados da revisão, não sobre a estrutura relacional.
  IF NEW.id IS DISTINCT FROM OLD.id
     OR NEW.veiculo_id IS DISTINCT FROM OLD.veiculo_id
     OR NEW.os_id IS DISTINCT FROM OLD.os_id
     OR NEW.retorno_de IS DISTINCT FROM OLD.retorno_de
     OR NEW.retorno_resp IS DISTINCT FROM OLD.retorno_resp
     OR NEW.registrada_em IS DISTINCT FROM OLD.registrada_em
  THEN
    RAISE EXCEPTION 'Não é permitido alterar os vínculos, a identidade ou o horário original da revisão.'
      USING ERRCODE = '42501';
  END IF;

  IF NOT omega_private.omega_pode_gerenciar_usuarios()
     AND NOT omega_private.omega_revisao_pode_editar(OLD.id)
  THEN
    RAISE EXCEPTION 'Edição bloqueada: prazo de 24 horas expirado, horário original indisponível ou revisão envolvida em reincidência.'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$function$


CREATE OR REPLACE FUNCTION omega_private.omega_usuario_ativo()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
 SET row_security TO 'off'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.omega_acessos oa
    WHERE oa.user_id = auth.uid()
      AND oa.ativo IS TRUE
      AND oa.tipo_perfil <> 'motorista'
  );
$function$


CREATE OR REPLACE FUNCTION public.omega_motoristas_get_secret(p_name text)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'vault', 'public', 'pg_temp'
AS $function$
DECLARE
  v text;
BEGIN
  IF coalesce(auth.jwt() ->> 'role', '') <> 'service_role' THEN
    RAISE EXCEPTION 'not allowed';
  END IF;
  IF p_name NOT IN ('omega_motoristas_password','omega_motoristas_cron_secret') THEN
    RAISE EXCEPTION 'invalid secret name';
  END IF;
  SELECT decrypted_secret INTO v
  FROM vault.decrypted_secrets
  WHERE name=p_name
  LIMIT 1;
  RETURN v;
END;
$function$


CREATE OR REPLACE FUNCTION public.omega_motoristas_session_valid(p_user_id uuid, p_session_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
 SET row_security TO 'off'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM auth.sessions s
    JOIN public.omega_motoristas_config c ON c.singleton IS TRUE
    WHERE s.id=p_session_id
      AND s.user_id=p_user_id
      AND c.user_id=p_user_id
      AND s.created_at >= c.atualizado_em
  );
$function$


CREATE OR REPLACE FUNCTION public.omega_motoristas_set_secret(p_name text, p_secret text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'vault', 'public', 'pg_temp'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  IF coalesce(auth.jwt() ->> 'role', '') <> 'service_role' THEN
    RAISE EXCEPTION 'not allowed';
  END IF;
  IF p_name NOT IN ('omega_motoristas_password','omega_motoristas_cron_secret') THEN
    RAISE EXCEPTION 'invalid secret name';
  END IF;
  IF p_secret IS NULL OR length(p_secret) < 20 THEN
    RAISE EXCEPTION 'invalid secret';
  END IF;

  SELECT id INTO v_id FROM vault.secrets WHERE name=p_name LIMIT 1;
  IF v_id IS NULL THEN
    PERFORM vault.create_secret(p_secret,p_name,'Credencial protegida do OmegaCMMS - produção');
  ELSE
    PERFORM vault.update_secret(v_id,p_secret,p_name,'Credencial protegida do OmegaCMMS - produção');
  END IF;
END;
$function$

SET LOCAL check_function_bodies = on;

-- Privilégios de schema e tabelas
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
REVOKE ALL ON SCHEMA omega_private FROM PUBLIC, anon, service_role;
GRANT USAGE ON SCHEMA omega_private TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, UPDATE ON TABLE public.anexos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.anexos TO service_role;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, UPDATE ON TABLE public.categorias TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.categorias TO service_role;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, UPDATE ON TABLE public.mecanicos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.mecanicos TO service_role;
GRANT SELECT ON TABLE public.omega_acessos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.omega_acessos TO service_role;
GRANT SELECT ON TABLE public.omega_auditoria TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.omega_auditoria TO service_role;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.omega_motoristas_config TO service_role;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, UPDATE ON TABLE public.ordens_servico TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.ordens_servico TO service_role;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, UPDATE ON TABLE public.revisoes TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.revisoes TO service_role;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, UPDATE ON TABLE public.veiculos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.veiculos TO service_role;

-- Revoga EXECUTE padrão e restaura apenas as permissões observadas no TESTE
REVOKE ALL ON FUNCTION omega_private.omega_anexo_revisao_proteger() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_os_definir_criador() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_os_validar_delete() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_pode_excluir_revisao() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_pode_gerenciar_usuarios() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_registrar_auditoria() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_revisao_definir_horario() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_revisao_pode_editar(uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_revisao_sincronizar_previsao_veiculo() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_revisao_tem_reincidencia(uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_revisao_validar_delete() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_revisao_validar_update() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_private.omega_usuario_ativo() FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_motoristas_get_secret(text) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_motoristas_session_valid(uuid,uuid) FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON FUNCTION omega_motoristas_set_secret(text,text) FROM PUBLIC, anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION omega_private.omega_pode_excluir_revisao() TO authenticated;
GRANT EXECUTE ON FUNCTION omega_private.omega_pode_gerenciar_usuarios() TO authenticated;
GRANT EXECUTE ON FUNCTION omega_private.omega_revisao_pode_editar(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION omega_private.omega_revisao_tem_reincidencia(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION omega_private.omega_usuario_ativo() TO authenticated;
GRANT EXECUTE ON FUNCTION public.omega_motoristas_get_secret(text) TO service_role;
GRANT EXECUTE ON FUNCTION public.omega_motoristas_session_valid(uuid, uuid) TO service_role;
GRANT EXECUTE ON FUNCTION public.omega_motoristas_set_secret(text, text) TO service_role;

-- Row Level Security e políticas
ALTER TABLE public.anexos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categorias ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.mecanicos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.omega_acessos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.omega_auditoria ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.omega_motoristas_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ordens_servico ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.revisoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.veiculos ENABLE ROW LEVEL SECURITY;
CREATE POLICY omega_anexos_criar_ativos ON public.anexos AS permissive FOR INSERT TO authenticated WITH CHECK (omega_private.omega_usuario_ativo());
CREATE POLICY omega_anexos_editar_os_ou_marcos ON public.anexos AS permissive FOR UPDATE TO authenticated USING ((omega_private.omega_usuario_ativo() AND ((revisao_id IS NULL) OR omega_private.omega_pode_excluir_revisao()))) WITH CHECK ((omega_private.omega_usuario_ativo() AND ((revisao_id IS NULL) OR omega_private.omega_pode_excluir_revisao())));
CREATE POLICY omega_anexos_excluir_os_ou_marcos ON public.anexos AS permissive FOR DELETE TO authenticated USING ((omega_private.omega_usuario_ativo() AND ((revisao_id IS NULL) OR omega_private.omega_pode_excluir_revisao())));
CREATE POLICY omega_anexos_leitura_ativos ON public.anexos AS permissive FOR SELECT TO authenticated USING (omega_private.omega_usuario_ativo());
CREATE POLICY omega_usuarios_ativos ON public.categorias AS permissive FOR ALL TO authenticated USING (omega_private.omega_usuario_ativo()) WITH CHECK (omega_private.omega_usuario_ativo());
CREATE POLICY omega_mecanicos_administra_delete ON public.mecanicos AS permissive FOR DELETE TO authenticated USING (omega_private.omega_pode_gerenciar_usuarios());
CREATE POLICY omega_mecanicos_administra_insert ON public.mecanicos AS permissive FOR INSERT TO authenticated WITH CHECK (omega_private.omega_pode_gerenciar_usuarios());
CREATE POLICY omega_mecanicos_administra_update ON public.mecanicos AS permissive FOR UPDATE TO authenticated USING (omega_private.omega_pode_gerenciar_usuarios()) WITH CHECK (omega_private.omega_pode_gerenciar_usuarios());
CREATE POLICY omega_mecanicos_leitura_ativos ON public.mecanicos AS permissive FOR SELECT TO authenticated USING (omega_private.omega_usuario_ativo());
CREATE POLICY omega_acessos_consultar_proprio ON public.omega_acessos AS permissive FOR SELECT TO authenticated USING ((user_id = ( SELECT auth.uid() AS uid)));
CREATE POLICY omega_auditoria_leitura_administradores ON public.omega_auditoria AS permissive FOR SELECT TO authenticated USING (omega_private.omega_pode_gerenciar_usuarios());
CREATE POLICY omega_os_criar_propria ON public.ordens_servico AS permissive FOR INSERT TO authenticated WITH CHECK ((omega_private.omega_usuario_ativo() AND (criado_por = ( SELECT auth.uid() AS uid))));
CREATE POLICY omega_os_editar_propria_ou_admin ON public.ordens_servico AS permissive FOR UPDATE TO authenticated USING ((omega_private.omega_usuario_ativo() AND ((criado_por = ( SELECT auth.uid() AS uid)) OR omega_private.omega_pode_gerenciar_usuarios()))) WITH CHECK ((omega_private.omega_usuario_ativo() AND ((criado_por = ( SELECT auth.uid() AS uid)) OR omega_private.omega_pode_gerenciar_usuarios())));
CREATE POLICY omega_os_excluir_admin ON public.ordens_servico AS permissive FOR DELETE TO authenticated USING (omega_private.omega_pode_gerenciar_usuarios());
CREATE POLICY omega_os_leitura_ativos ON public.ordens_servico AS permissive FOR SELECT TO authenticated USING (omega_private.omega_usuario_ativo());
CREATE POLICY omega_revisoes_criar_ativos ON public.revisoes AS permissive FOR INSERT TO authenticated WITH CHECK (omega_private.omega_usuario_ativo());
CREATE POLICY omega_revisoes_editar_regra_24h ON public.revisoes AS permissive FOR UPDATE TO authenticated USING (omega_private.omega_revisao_pode_editar(id)) WITH CHECK (omega_private.omega_revisao_pode_editar(id));
CREATE POLICY omega_revisoes_excluir_marcos ON public.revisoes AS permissive FOR DELETE TO authenticated USING (omega_private.omega_pode_excluir_revisao());
CREATE POLICY omega_revisoes_leitura_ativos ON public.revisoes AS permissive FOR SELECT TO authenticated USING (omega_private.omega_usuario_ativo());
CREATE POLICY omega_veiculos_criar_ativos ON public.veiculos AS permissive FOR INSERT TO authenticated WITH CHECK (omega_private.omega_usuario_ativo());
CREATE POLICY omega_veiculos_editar_ativos ON public.veiculos AS permissive FOR UPDATE TO authenticated USING (omega_private.omega_usuario_ativo()) WITH CHECK (omega_private.omega_usuario_ativo());
CREATE POLICY omega_veiculos_excluir_sem_historico_ou_marcos ON public.veiculos AS permissive FOR DELETE TO authenticated USING ((omega_private.omega_usuario_ativo() AND (omega_private.omega_pode_excluir_revisao() OR ((NOT (EXISTS ( SELECT 1
   FROM revisoes r
  WHERE (r.veiculo_id = veiculos.id)))) AND (NOT (EXISTS ( SELECT 1
   FROM ordens_servico o
  WHERE ((o.veiculo_id = veiculos.id) AND ((o.retorno_de IS NOT NULL) OR ((jsonb_typeof(COALESCE(o.retornos, '[]'::jsonb)) = 'array'::text) AND (jsonb_array_length(COALESCE(o.retornos, '[]'::jsonb)) > 0)))))))))));
CREATE POLICY omega_veiculos_leitura_ativos ON public.veiculos AS permissive FOR SELECT TO authenticated USING (omega_private.omega_usuario_ativo());
CREATE POLICY os_fotos_atualizar_ativos ON storage.objects AS permissive FOR UPDATE TO authenticated USING (((bucket_id = 'os-fotos'::text) AND omega_private.omega_usuario_ativo())) WITH CHECK (((bucket_id = 'os-fotos'::text) AND omega_private.omega_usuario_ativo()));
CREATE POLICY os_fotos_excluir_com_protecao_revisao ON storage.objects AS permissive FOR DELETE TO authenticated USING (((bucket_id = 'os-fotos'::text) AND omega_private.omega_usuario_ativo() AND (omega_private.omega_pode_excluir_revisao() OR (NOT (EXISTS ( SELECT 1
   FROM anexos a
  WHERE ((a.caminho = objects.name) AND (a.revisao_id IS NOT NULL))))))));
CREATE POLICY os_fotos_leitura_ativos ON storage.objects AS permissive FOR SELECT TO authenticated USING (((bucket_id = 'os-fotos'::text) AND omega_private.omega_usuario_ativo()));
CREATE POLICY os_fotos_upload_ativos ON storage.objects AS permissive FOR INSERT TO authenticated WITH CHECK (((bucket_id = 'os-fotos'::text) AND omega_private.omega_usuario_ativo()));

-- Triggers
CREATE TRIGGER omega_anexo_revisao_proteger BEFORE DELETE OR UPDATE ON anexos FOR EACH ROW EXECUTE FUNCTION omega_private.omega_anexo_revisao_proteger();
CREATE TRIGGER omega_auditoria_anexos AFTER INSERT OR DELETE OR UPDATE ON anexos FOR EACH ROW EXECUTE FUNCTION omega_private.omega_registrar_auditoria();
CREATE TRIGGER omega_auditoria_categorias AFTER INSERT OR DELETE OR UPDATE ON categorias FOR EACH ROW EXECUTE FUNCTION omega_private.omega_registrar_auditoria();
CREATE TRIGGER omega_auditoria_mecanicos AFTER INSERT OR DELETE OR UPDATE ON mecanicos FOR EACH ROW EXECUTE FUNCTION omega_private.omega_registrar_auditoria();
CREATE TRIGGER omega_auditoria_ordens_servico AFTER INSERT OR DELETE OR UPDATE ON ordens_servico FOR EACH ROW EXECUTE FUNCTION omega_private.omega_registrar_auditoria();
CREATE TRIGGER omega_os_definir_criador BEFORE INSERT OR UPDATE ON ordens_servico FOR EACH ROW EXECUTE FUNCTION omega_private.omega_os_definir_criador();
CREATE TRIGGER omega_os_validar_delete BEFORE DELETE ON ordens_servico FOR EACH ROW EXECUTE FUNCTION omega_private.omega_os_validar_delete();
CREATE TRIGGER omega_auditoria_revisoes AFTER INSERT OR DELETE OR UPDATE ON revisoes FOR EACH ROW EXECUTE FUNCTION omega_private.omega_registrar_auditoria();
CREATE TRIGGER omega_revisao_definir_horario BEFORE INSERT ON revisoes FOR EACH ROW EXECUTE FUNCTION omega_private.omega_revisao_definir_horario();
CREATE TRIGGER omega_revisao_sincronizar_previsao_veiculo AFTER UPDATE ON revisoes FOR EACH ROW EXECUTE FUNCTION omega_private.omega_revisao_sincronizar_previsao_veiculo();
CREATE TRIGGER omega_revisao_validar_delete BEFORE DELETE ON revisoes FOR EACH ROW EXECUTE FUNCTION omega_private.omega_revisao_validar_delete();
CREATE TRIGGER omega_revisao_validar_update BEFORE UPDATE ON revisoes FOR EACH ROW EXECUTE FUNCTION omega_private.omega_revisao_validar_update();
CREATE TRIGGER omega_auditoria_veiculos AFTER INSERT OR DELETE OR UPDATE ON veiculos FOR EACH ROW EXECUTE FUNCTION omega_private.omega_registrar_auditoria();

-- Comentários
COMMENT ON TABLE public.omega_acessos IS 'Vincula uma conta individual do Supabase a um mecanico. Escrita somente pelo backend administrativo.';
COMMENT ON TABLE public.omega_auditoria IS 'Historico de alteracoes do OmegaCMMS. Os gatilhos serao ativados apos a migracao do login individual.';

COMMIT;
