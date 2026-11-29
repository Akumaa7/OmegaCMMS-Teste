# Status real do OmegaCMMS — 29/11/2026

Este documento complementa e prevalece sobre os status antigos dos documentos de planejamento abaixo, que foram escritos antes da implantação real.

## Supabase de produção

- Projeto: `uajvhqtxeuetsogwwthj`.
- A migração de segurança e auditoria foi aplicada em 29/11/2026. A lista de migrações do Supabase confirmou a versão `20261129132815`, nome `seguranca_auditoria`.
- A Edge Function `gerenciar-usuarios` está implantada e ACTIVE, versão 1, com verificação JWT habilitada.
- Marcos possui vínculo ativo em `omega_acessos` e permissão `pode_gerenciar_usuarios=true`.
- As tabelas `omega_acessos` e `omega_auditoria` existem e têm RLS habilitado.
- A função administrativa valida o usuário autenticado e consulta a permissão no banco; não confia apenas em metadados do JWT.
- A auditoria das tabelas operacionais é feita por triggers. Ações administrativas executadas pela Edge Function precisam ser registradas explicitamente por ela, pois gravações com service role não têm `auth.uid()` na sessão SQL.

## Atenção ao arquivo SQL histórico

O cabeçalho de `supabase/migrations/20261129_seguranca_auditoria.sql` e alguns documentos antigos ainda dizem que a migração não foi executada. Essa informação ficou desatualizada. **Não execute novamente esse SQL no projeto de produção só porque o documento antigo diz que está pendente.** Qualquer nova alteração exige revisão e autorização.

## Repositórios

- `OmegaCMMS`: repositório original; a branch `main` continua sendo a versão de produção do GitHub Pages.
- `OmegaCMMS-Teste`: cópia separada da branch `auth-individual-dev`, destinada a validação.
- A criação e atualização deste repositório de teste não alteraram o repositório original.

## Pendências antes de usar o site de teste

1. Decidir se a versão de teste usará o Supabase de produção ou um projeto Supabase separado.
2. Se for publicada agora, lembrar que o frontend copiado aponta para o Supabase de produção e pode alterar dados reais.
3. Testar login, troca de usuário, filas offline e fotos antes de considerar a versão pronta para uso.
4. Não mesclar alterações em `main` do repositório original sem testes e autorização explícita.
