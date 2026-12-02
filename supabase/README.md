# Supabase — OmegaCMMS TESTE

## Limites do ambiente

Este diretório pertence exclusivamente ao projeto Supabase TESTE (`ktqkmweyunyzqgxudrbg`). Não aplicar migrações nem implantar funções na produção sem revisão e autorização explícita.

## Histórico remoto de migrações — 2026-12-02

O banco TESTE registra **25 migrações aplicadas**. A pasta `migrations/` contém **16 arquivos com versões correspondentes** ao histórico remoto; ainda faltam os SQLs originais de nove versões antigas:

- `20261129135934` — `omega_schema_base`
- `20261129135942` — `omega_security_audit`
- `20261129210935` — `permissoes_ordens_servico`
- `20261130222037` — `motoristas_role_and_vault_credentials`
- `20261130222053` — `motoristas_rotation_metadata_and_vault`
- `20261130222110` — `enable_motoristas_weekly_scheduler`
- `20261130222420` — `fix_vault_secret_rotation`
- `20261130222847` — `invalidate_old_motoristas_sessions`
- `20261130233750` — `add_real_event_timestamps`

Três arquivos antigos foram movidos para `archive/` porque não eram migrações remotas reexecutáveis. Permanecem preservados apenas como referência.

**Não executar `supabase db push`, `supabase db reset` ou `supabase migration repair` para tentar resolver o histórico.** Não inventar arquivos vazios nem marcar versões como aplicadas sem os SQLs originais.

## Baseline (fotografia estrutural)

O arquivo `baseline/20261202_omega_test_schema_snapshot.sql` foi gerado por leitura do banco TESTE em 2026-12-02. Ele documenta a estrutura atual da aplicação: tabelas, constraints, chaves estrangeiras, índices, funções, políticas RLS, triggers e grants.

**Esse snapshot é referência para revisão, não uma migração pronta para execução.** Antes de usá-lo para construir um banco novo, é obrigatório testá-lo num projeto/branch descartável e validar dependências e ordem de execução.

O snapshot não contém e não deve conter:
- Registros de veículos, OS, revisões, mecânicos ou auditoria.
- Contas e senhas de `auth.users`.
- Valores dos segredos do Vault.
- Arquivos/fotos de `storage.objects`.
- Código das Edge Functions (mantido em `functions/`).
- Configuração do projeto Supabase, SMTP, URLs, JWT secrets ou chaves privadas.

A recriação completa do serviço também precisa provisionar os esquemas gerenciados do Supabase (`auth`, `storage`, `vault`), extensões, bucket, secrets, Edge Functions e cron. O snapshot SQL sozinho não faz isso.

## Edge Functions — versão implantada no TESTE

Fontes recuperadas do próprio projeto Supabase TESTE e sincronizadas no repositório:

| Função | Versão remota | Verificação JWT |
|---|---:|---|
| `motoristas-admin` | 13 | Desativada; a função valida sessão administrativa ou assinatura HMAC do cron |
| `motoristas-dados` | 8 | Ativada |
| `gerenciar-usuarios` | 7 | Ativada |

Dependências compartilhadas versionadas:
- `functions/_shared/cron-hmac.ts`
- `functions/_shared/motorist-access.ts`

A configuração correspondente está em `config.toml`. Não implantar funções de produção a partir deste repositório sem conferir o alvo.

## Storage de fotos

- Bucket: `os-fotos`
- Privado (`public=false`)
- Limite atual: 3 MiB por arquivo
- MIME permitido: JPEG
- Objetos existentes na captura: 14
- Políticas de leitura, envio, atualização e exclusão estão incluídas no snapshot; o bucket e seus arquivos precisam ser provisionados separadamente.

## Extensões e rotação automática

- `pg_net` versão 0.20.4 está no esquema interno `extensions`; suas funções continuam no esquema `net`.
- `pg_cron` versão 1.6.4 está ativo.
- A fila de requisições do `pg_net` estava vazia na mudança de esquema. As 72 respostas antigas foram preservadas em `omega_private.pg_net_http_response_archive`.
- Cron `omega-motoristas-password-rotation`: ativo, a cada 5 minutos.
- O comando cron atual usa os secrets Vault `project_url`, `secret_key` e `omega_motoristas_cron_secret`, e chama `motoristas-admin` com payload assinado HMAC.
- O Vault contém os nomes `omega_motoristas_cron_secret`, `omega_motoristas_password`, `project_url`, `publishable_key` e `secret_key`. Valores não são exportados para Git.

## Limitação conhecida

A proteção contra senhas vazadas do Supabase Auth permanece desativada por limitação do plano atual. Não tentar contornar a exigência do plano pago.

A tabela `public.omega_motoristas_config` permanece com RLS habilitado e sem políticas de acesso direto; a Edge Function privilegiada é o caminho autorizado. Isso é intencional.
