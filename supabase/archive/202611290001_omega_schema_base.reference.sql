-- ARQUIVO HISTÓRICO — NÃO É UMA MIGRAÇÃO REEXECUTÁVEL.
-- Este arquivo estava na pasta migrations, mas seu prefixo (202611290001)
-- não corresponde à versão remota 20261129135934.
-- Também contém configuração antiga do bucket os-fotos (público).
-- Mantido apenas como referência; não aplicar em banco algum.

-- Esquema-base do OmegaCMMS para ambiente isolado de testes.
-- Recria somente estrutura; nenhum dado da operação real é copiado.

create table public.veiculos (
  id uuid primary key,
  placa text not null unique,
  chassi text unique,
  marca text not null,
  modelo text not null,
  ano integer,
  cor text,
  km integer default 0,
  setor text,
  prox_km integer,
  prox_data date
);

create table public.categorias (
  id uuid primary key,
  nome text not null,
  palavras text,
  cor text not null default '#5f6b7a'
);

create table public.mecanicos (
  id uuid primary key,
  nome text not null
);

create table public.ordens_servico (
  id uuid primary key,
  veiculo_id uuid not null references public.veiculos(id) on delete cascade,
  descricao text not null,
  prioridade text default 'normal',
  solicitante text,
  data date not null,
  status text default 'aberta',
  resolvida_em date,
  resolvida_por text,
  categoria uuid,
  retorno_de uuid,
  retorno_resp text check (retorno_resp in ('sim','nao','nsei'))
);

create table public.revisoes (
  id uuid primary key,
  veiculo_id uuid not null references public.veiculos(id) on delete cascade,
  data date not null,
  tipo text not null check (tipo in ('preventiva','corretiva')),
  km integer not null,
  descricao text not null,
  pecas text,
  custo numeric default 0,
  prox_km integer,
  prox_data date,
  mecanico_nome text not null,
  categoria uuid,
  os_id uuid references public.ordens_servico(id) on delete set null,
  retorno_de uuid references public.revisoes(id) on delete set null,
  retorno_resp text check (retorno_resp in ('sim','nao','nsei')),
  causa_raiz text
);

alter table public.ordens_servico
  add constraint ordens_servico_retorno_de_fkey
  foreign key (retorno_de) references public.revisoes(id) on delete set null;

create table public.anexos (
  id uuid primary key,
  os_id uuid references public.ordens_servico(id) on delete cascade,
  revisao_id uuid references public.revisoes(id) on delete cascade,
  etapa text not null default 'abertura' check (etapa in ('abertura','resposta')),
  caminho text not null,
  legenda text,
  criado_em timestamptz default now()
);

create table public.omega_acessos (
  user_id uuid primary key references auth.users(id) on delete restrict,
  mecanico_id uuid not null unique references public.mecanicos(id) on delete restrict,
  usuario text not null unique
    check (usuario = lower(btrim(usuario)) and usuario ~ '^[a-z0-9][a-z0-9._-]{2,29}$')
    check (char_length(usuario) between 3 and 30),
  pode_gerenciar_usuarios boolean not null default false,
  ativo boolean not null default true,
  criado_em timestamptz not null default now()
);

create table public.omega_auditoria (
  id bigint generated always as identity primary key,
  tabela text not null,
  registro_id text,
  operacao text not null check (operacao in ('INSERT','UPDATE','DELETE')),
  ator_id uuid,
  ator_usuario text,
  ator_nome text,
  dados_anteriores jsonb,
  dados_novos jsonb,
  criado_em timestamptz not null default now()
);

create index anexos_os_idx on public.anexos using btree (os_id);
create index anexos_revisao_idx on public.anexos using btree (revisao_id);
create index os_vei_cat_idx on public.ordens_servico using btree (veiculo_id, categoria);
create index os_veiculo_idx on public.ordens_servico using btree (veiculo_id, status);
create index revisoes_os_idx on public.revisoes using btree (os_id);
create index revisoes_vei_cat_idx on public.revisoes using btree (veiculo_id, categoria);
create index revisoes_veiculo_idx on public.revisoes using btree (veiculo_id, data desc);
create index omega_auditoria_criado_em_idx on public.omega_auditoria using btree (criado_em desc);
create index omega_auditoria_registro_idx on public.omega_auditoria using btree (tabela, registro_id, criado_em desc);

alter table public.veiculos enable row level security;
alter table public.categorias enable row level security;
alter table public.mecanicos enable row level security;
alter table public.ordens_servico enable row level security;
alter table public.revisoes enable row level security;
alter table public.anexos enable row level security;
alter table public.omega_acessos enable row level security;
alter table public.omega_auditoria enable row level security;

grant usage on schema public to authenticated, service_role;
grant select, insert, update, delete on
  public.veiculos, public.categorias, public.mecanicos,
  public.ordens_servico, public.revisoes, public.anexos,
  public.omega_acessos, public.omega_auditoria
to authenticated, service_role;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('os-fotos', 'os-fotos', true, 3145728, array['image/jpeg'])
on conflict (id) do nothing;

create policy os_fotos_logados
on storage.objects
for all to authenticated
using (bucket_id = 'os-fotos')
with check (bucket_id = 'os-fotos');
