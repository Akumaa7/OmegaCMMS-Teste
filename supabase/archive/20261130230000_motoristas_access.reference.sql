-- ARQUIVO HISTÓRICO — NÃO É UMA MIGRAÇÃO REMOTA.
-- É uma consolidação posterior e não corresponde às cinco versões remotas
-- 20261130222037 a 20261130222847. Contém agendamento e credenciais antigos.
-- Mantido apenas como referência; não aplicar em banco algum.
-- OmegaCMMS-Teste: perfil compartilhado somente leitura para motoristas.
-- Esta migração foi aplicada no projeto Supabase de TESTE. Não aplicar em produção sem nova revisão.
create extension if not exists pg_cron;
create extension if not exists pg_net;

alter table public.omega_acessos alter column mecanico_id drop not null;
alter table public.omega_acessos add column if not exists tipo_perfil text not null default 'mecanico';
do $$ begin
 if not exists (select 1 from pg_constraint where conname='omega_acessos_tipo_perfil_check') then
  alter table public.omega_acessos add constraint omega_acessos_tipo_perfil_check check (tipo_perfil in ('mecanico','administrador','motorista'));
 end if;
end $$;

create or replace function omega_private.omega_usuario_ativo()
returns boolean language sql stable security definer
set search_path to 'public','pg_temp' set row_security to 'off'
as $$
 select exists (
  select 1 from public.omega_acessos oa
  where oa.user_id=auth.uid() and oa.ativo is true
    and oa.tipo_perfil <> 'motorista'
 );
$$;

create table if not exists public.omega_motoristas_config (
 singleton boolean primary key default true check (singleton),
 user_id uuid references auth.users(id) on delete set null,
 senha_expira_em timestamptz,
 atualizado_em timestamptz not null default now()
);
alter table public.omega_motoristas_config enable row level security;
revoke all on public.omega_motoristas_config from anon, authenticated;
grant all on public.omega_motoristas_config to service_role;

create or replace function public.omega_motoristas_set_secret(p_name text,p_secret text)
returns void language plpgsql security definer
set search_path to 'vault','public','pg_temp'
as $$
declare v_id uuid;
begin
 if coalesce(auth.role(),'') <> 'service_role' then raise exception 'not allowed'; end if;
 if p_name not in ('omega_motoristas_password','omega_motoristas_cron_secret') then raise exception 'invalid secret name'; end if;
 if p_secret is null or length(p_secret)<20 then raise exception 'invalid secret'; end if;
 select id into v_id from vault.secrets where name=p_name limit 1;
 if v_id is null then
  perform vault.create_secret(p_secret,p_name,'Credencial protegida do OmegaCMMS - ambiente de teste');
 else
  perform vault.update_secret(v_id,p_secret,p_name,'Credencial protegida do OmegaCMMS - ambiente de teste');
 end if;
end; $$;

create or replace function public.omega_motoristas_get_secret(p_name text)
returns text language plpgsql stable security definer
set search_path to 'vault','public','pg_temp'
as $$
declare v text;
begin
 if coalesce(auth.role(),'') <> 'service_role' then raise exception 'not allowed'; end if;
 if p_name not in ('omega_motoristas_password','omega_motoristas_cron_secret') then raise exception 'invalid secret name'; end if;
 select decrypted_secret into v from vault.decrypted_secrets where name=p_name limit 1;
 return v;
end; $$;

create or replace function public.omega_motoristas_session_valid(p_user_id uuid,p_session_id uuid)
returns boolean language sql stable security definer
set search_path to 'public','auth','pg_temp' set row_security to 'off'
as $$
 select exists(
  select 1 from auth.sessions s
  join public.omega_motoristas_config c on c.singleton is true
  where s.id=p_session_id and s.user_id=p_user_id
    and c.user_id=p_user_id and s.created_at >= c.atualizado_em
 );
$$;

revoke all on function public.omega_motoristas_set_secret(text,text) from public,anon,authenticated;
revoke all on function public.omega_motoristas_get_secret(text) from public,anon,authenticated;
revoke all on function public.omega_motoristas_session_valid(uuid,uuid) from public,anon,authenticated;
grant execute on function public.omega_motoristas_set_secret(text,text) to service_role;
grant execute on function public.omega_motoristas_get_secret(text) to service_role;
grant execute on function public.omega_motoristas_session_valid(uuid,uuid) to service_role;

-- Verificação horária; a função só gira a senha quando os 7 dias venceram.
do $$ declare j bigint; begin
 select jobid into j from cron.job where jobname='omega-motoristas-password-rotation' limit 1;
 if j is not null then perform cron.unschedule(j); end if;
end $$;
select cron.schedule(
 'omega-motoristas-password-rotation','0 * * * *',
 $job$
 select net.http_post(
  url := 'https://ktqkmweyunyzqgxudrbg.supabase.co/functions/v1/motoristas-admin',
  headers := jsonb_build_object(
   'Content-Type','application/json',
   'apikey','sb_publishable_lLYiZQrBc3DxAAsBqMoPDQ_TN_w4hAk',
   'x-omega-cron-secret',(select decrypted_secret from vault.decrypted_secrets where name='omega_motoristas_cron_secret' limit 1)
  ),
  body := '{"action":"rotate"}'::jsonb,
  timeout_milliseconds := 10000
 );
 $job$
);
