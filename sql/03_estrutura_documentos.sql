-- Fonte dos documentos e controle de reindexação. Aplicado como migration "fonte_documentos".
-- O texto vem dos arquivos .md (data/documentos) via scripts/gerar-sql-documentos.mjs.

create table public.documentos_fonte (
  documento_id text primary key,
  documento text not null,
  nivel text not null check (nivel in ('plataforma', 'vendedor')),
  vendedor_id text references public.vendedores(id),
  conteudo text not null,
  hash text generated always as (md5(conteudo || documento)) stored,
  atualizado_em timestamptz not null default now(),
  check ((nivel = 'plataforma' and vendedor_id is null) or (nivel = 'vendedor' and vendedor_id is not null))
);

-- O controle passa a usar o id do documento (a tabela estava vazia)
drop table public.documentos_indice;
create table public.documentos_indice (
  documento_id text primary key,
  hash text not null,
  trechos int not null,
  indexado_em timestamptz not null default now()
);

-- Documentos novos ou alterados desde a última indexação
create view public.documentos_pendentes
with (security_invoker = true) as
select f.documento_id, f.documento, f.nivel, coalesce(f.vendedor_id, '') as vendedor_id, f.conteudo, f.hash
from public.documentos_fonte f
left join public.documentos_indice i on i.documento_id = f.documento_id
where i.hash is distinct from f.hash;

alter table public.documentos_fonte enable row level security;
alter table public.documentos_indice enable row level security;
