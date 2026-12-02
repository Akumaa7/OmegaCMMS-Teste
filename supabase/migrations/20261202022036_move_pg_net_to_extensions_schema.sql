-- Move pg_net para o esquema interno extensions, conforme orientação oficial do Supabase.
-- pg_net não é relocável: a extensão precisa ser removida e instalada novamente.
-- A fila estava vazia antes da operação. As 72 respostas históricas foram preservadas
-- em omega_private.pg_net_http_response_archive, fora dos esquemas expostos pela API.

CREATE TABLE IF NOT EXISTS omega_private.pg_net_http_response_archive (
  id bigint NOT NULL,
  status_code integer,
  content_type text,
  headers jsonb,
  content text,
  timed_out boolean,
  error_msg text,
  created timestamptz NOT NULL,
  archived_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  PRIMARY KEY (id, created)
);

INSERT INTO omega_private.pg_net_http_response_archive
  (id, status_code, content_type, headers, content, timed_out, error_msg, created)
SELECT id, status_code, content_type, headers, content, timed_out, error_msg, created
FROM net._http_response
ON CONFLICT (id, created) DO NOTHING;

REVOKE ALL ON TABLE omega_private.pg_net_http_response_archive FROM PUBLIC, anon, authenticated;

DROP EXTENSION pg_net;
CREATE EXTENSION pg_net WITH SCHEMA extensions;
