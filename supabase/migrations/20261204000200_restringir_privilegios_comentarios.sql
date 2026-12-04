-- Restringe os privilégios da tabela de comentários ao necessário para o app.
-- A leitura e inclusão continuam protegidas pelas políticas RLS.
BEGIN;
REVOKE ALL ON TABLE public.os_problema_comentarios FROM anon, authenticated;
GRANT SELECT, INSERT ON TABLE public.os_problema_comentarios TO authenticated;
COMMIT;