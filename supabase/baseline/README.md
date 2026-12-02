# Baseline estrutural do OmegaCMMS TESTE

## O que é

O arquivo `20261202_omega_test_schema_snapshot.sql` é uma fotografia da estrutura viva do banco TESTE, capturada em 2026-12-02. Serve para recuperar o ponto de partida do sistema e apoiar uma futura reconstrução limpa do histórico de migrações.

## O que ele contém

- 9 tabelas de negócio no esquema `public` e a tabela interna de arquivo em `omega_private`.
- Colunas, tipos, valores padrão e identidade.
- PKs, UNIQUEs, CHECKs e FKs.
- Índices adicionais.
- Funções do Omega.
- Privilégios observados para `authenticated` e `service_role`.
- RLS, políticas do aplicativo e políticas do bucket `os-fotos`.
- Triggers e comentários de tabelas.

## O que ele NÃO contém

- Dados das tabelas (veículos, OS, revisões, funcionários, auditoria).
- Contas Auth e credenciais.
- Segredos ou valores descriptografados do Vault.
- Arquivos armazenados no Storage.
- Esquemas internos completos do Supabase.
- Configuração SMTP, JWT secrets, API keys ou configurações do painel.
- Código das Edge Functions (fica em `../functions/`).

## Cuidados antes de qualquer execução

Este arquivo **não foi executado** e **não deve ser aplicado no banco TESTE atual**. Foi gerado por introspecção SQL e ainda precisa ser testado num projeto/branch descartável. Há dependências com recursos gerenciados pelo Supabase (`auth.users`, `storage.objects`, Vault, funções `auth.uid()`/`auth.jwt()`) e com o bucket `os-fotos`.

A validação correta será:
1. Criar um ambiente temporário isolado, sem tocar no banco TESTE ou PRODUÇÃO.
2. Preparar os recursos Supabase gerenciados e extensões necessárias.
3. Aplicar o snapshot nesse ambiente vazio.
4. Comparar tabelas, constraints, índices, funções, políticas e triggers com o banco TESTE.
5. Exercitar os fluxos de OS, revisões, anexos, permissões e motoristas.
6. Só então decidir como transformar esse ponto de partida em baseline oficial para instalações novas.

Não rodar `supabase db reset`, `supabase db push` ou `supabase migration repair` nos ambientes existentes para tentar validar este arquivo.

## Recursos externos registrados na captura

- Bucket `os-fotos`: privado, JPEG, 3 MiB, 14 objetos existentes (os objetos não são copiados).
- Extensões: `pg_cron` 1.6.4, `pg_net` 0.20.4 em `extensions`, `pgcrypto` 1.3, `uuid-ossp` 1.1, `supabase_vault` 0.3.2 e `pg_stat_statements` 1.11.
- Cron: `omega-motoristas-password-rotation`, ativo a cada 5 minutos. Usa Vault e assinatura HMAC.
- Edge Functions ativas: `motoristas-admin` v13 (JWT verificado pela própria função), `motoristas-dados` v8 e `gerenciar-usuarios` v7. As fontes e dependências compartilhadas foram sincronizadas no repositório.
