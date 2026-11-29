# OmegaCMMS — ambiente de teste

Este repositório contém uma cópia da branch `auth-individual-dev` para testar a interface de login individual sem alterar o repositório original `OmegaCMMS`.

## Atenção: banco de dados

**Esta cópia ainda aponta para o mesmo projeto Supabase usado pelo sistema atual.** Portanto, entrar no site de teste pode autenticar normalmente, mas operações de cadastro, edição, exclusão, fotos e sincronização podem afetar os dados reais da Omega.

Até existir um banco Supabase separado para testes:
- use o site apenas para verificar a tela e o login;
- não crie, edite ou exclua veículos, revisões, ordens de serviço ou mecânicos;
- não teste criação/desativação de contas sem combinar antes.

## Publicação

O workflow `.github/workflows/deploy-pages.yml` publica automaticamente a branch `main` no GitHub Pages.

No GitHub, abra **Settings → Pages → Build and deployment → Source** e selecione **GitHub Actions**. Depois, acompanhe a publicação em **Actions**.

O repositório original e sua branch `main` não foram modificados.
