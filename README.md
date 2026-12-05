# Omega CMMS — ambiente de teste

Este repositório publica a versão de testes do Omega CMMS pelo GitHub Pages.

## Separação dos ambientes

- **Frontend de teste:** `Akumaa7/OmegaCMMS-Teste`
- **Supabase de teste:** projeto `ktqkmweyunyzqgxudrbg`
- **Produção:** repositório `Akumaa7/OmegaCMMS` e projeto Supabase próprio, separados deste ambiente.

O `index.html` deste repositório está configurado para o endpoint do Supabase de teste. As alterações visuais e de navegação feitas aqui não alteram o repositório nem o banco de produção.

**Cuidados:** não copie chaves, URLs ou configurações de produção para este repositório. Não execute migrações, alterações de RLS, funções ou Storage sem revisar o efeito no projeto de teste e conferir o alvo antes da execução.

## Publicação

O workflow `.github/workflows/deploy-pages.yml` valida a sintaxe JavaScript e publica a branch `main` no GitHub Pages.

Acompanhe a publicação em **Actions → Publicar versão de testes no GitHub Pages**.

## Banco de teste

O banco de teste possui dados próprios e estrutura versionada em `supabase/migrations/`, além do snapshot de referência em `supabase/baseline/`. Não use `db reset` ou comandos de recriação para “sincronizar” ambientes. Preserve registros, histórico, contas e fotos existentes.
