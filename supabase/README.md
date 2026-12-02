# Supabase — OmegaCMMS TESTE

## Ambiente e limites

Este diretório pertence exclusivamente ao projeto Supabase TESTE (`ktqkmweyunyzqgxudrbg`). Não executar estas migrações na produção sem revisão e promoção explícita.

## Estado do histórico remoto — 2026-12-02

O banco TESTE registra **25 migrações aplicadas**. A pasta `migrations/` agora contém **16 arquivos com versões correspondentes** ao histórico remoto; ainda faltam os SQLs originais de **9 versões remotas antigas**:

- `20261129135934` — `omega_schema_base`
- `20261129135942` — `omega_security_audit`
- `20261129210935` — `permissoes_ordens_servico`
- `20261130222037` — `motoristas_role_and_vault_credentials`
- `20261130222053` — `motoristas_rotation_metadata_and_vault`
- `20261130222110` — `enable_motoristas_weekly_scheduler`
- `20261130222420` — `fix_vault_secret_rotation`
- `20261130222847` — `invalidate_old_motoristas_sessions`
- `20261130233750` — `add_real_event_timestamps`

Três arquivos antigos foram movidos para `supabase/archive/` porque não eram migrações remotas reexecutáveis: um tinha timestamp divergente e configuração antiga do bucket; outro declarava expressamente que nunca foi executado; o arquivo de motoristas era uma consolidação posterior, com versão e agendamento antigos. Eles ficam preservados apenas como referência.

**Não executar `supabase db push`, `supabase db reset` nem `supabase migration repair` para tentar resolver isso automaticamente.** O banco está funcionando e os SQLs originais dessas 11 versões não estão no repositório. A correção definitiva exige reconstruir um baseline completo a partir do esquema remoto, revisar o arquivo gerado e testar a recriação em um banco descartável antes de alterar o fluxo normal. Não inventar migrações vazias nem marcar versões como aplicadas sem ter o SQL correspondente.

As fontes correspondentes recuperadas e versionadas incluem também `20261130052450_privacidade_os_fotos.sql` e `20261201105147_fix_motoristas_admin_profile.sql`. As migrações recentes com fonte correspondente são:
- `20261202021103_allow_reopening_attachment_stages.sql`
- `20261202021226_remove_duplicate_mechanics_select_policy.sql`
- `20261202022036_move_pg_net_to_extensions_schema.sql`

## Extensões e tarefas agendadas

- `pg_net` está instalado no esquema interno `extensions`; as funções de rede continuam no esquema `net`.
- A tabela de fila estava vazia durante a mudança. As 72 respostas antigas foram preservadas em `omega_private.pg_net_http_response_archive`.
- O cron `omega-motoristas-password-rotation` continua ativo a cada 5 minutos. Conferir sua execução após qualquer alteração de extensão.
- A rotação compartilhada usa Vault, pg_cron e pg_net; conferir segredos e cron ao promover.

## Outros componentes operacionais

- As Edge Functions `motoristas-admin` e `motoristas-dados` são implantadas separadamente das migrações SQL.
- O bucket privado `os-fotos` e suas políticas de Storage são parte do fluxo de OS e revisões.
- A proteção contra senhas vazadas do Supabase Auth permanece desativada por limitação do plano atual; não tentar contornar a exigência do plano pago.
