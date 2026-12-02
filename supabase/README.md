# Supabase — OmegaCMMS TESTE

## Ambiente

Este diretório pertence exclusivamente ao projeto Supabase TESTE. Não executar estas migrações na produção sem revisão e promoção explícita.

## Atenção: histórico de migrações

Em 2026-12-02, o projeto Supabase TESTE registra 24 migrações aplicadas, enquanto a pasta `migrations/` contém um histórico-fonte parcialmente consolidado (alguns arquivos antigos agrupam alterações e seus nomes/versões não correspondem individualmente ao histórico remoto).

Por isso, **não executar `supabase db push` nem tentar reconciliar versões automaticamente** até reconstruir e conferir o histórico original. As alterações recentes devem ser promovidas usando seus arquivos de migração com versões exatas e validação das dependências.

As migrações `20261202021103_allow_reopening_attachment_stages.sql` e `20261202021226_remove_duplicate_mechanics_select_policy.sql` correspondem a alterações já aplicadas no Supabase TESTE.

## Dependências operacionais

- As Edge Functions `motoristas-admin` e `motoristas-dados` são implantadas separadamente das migrações SQL.
- A rotação compartilhada usa Vault, pg_cron e pg_net; conferir segredos e cron ao promover.
- O bucket `os-fotos` e suas políticas de Storage são parte do fluxo de OS e revisões.
