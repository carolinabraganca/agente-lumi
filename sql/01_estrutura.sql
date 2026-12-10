-- Projeto 2: agente de suporte da Lumi (dados fictícios)
-- Estrutura do banco no Supabase. Aplicado como migration "estrutura_inicial".

-- 1. Extensão de vetores
create extension if not exists vector with schema extensions;

-- 2. Vendedores
create table public.vendedores (
  id text primary key,
  nome text not null,
  categoria text not null,
  origem_envio text not null
);

-- 3. Pedidos
create table public.pedidos (
  numero_pedido text primary key,
  email_cliente text not null,
  nome_cliente text not null,
  vendedor_id text not null references public.vendedores(id),
  produto text not null,
  origem_estoque text not null check (origem_estoque in ('plataforma', 'vendedor')),
  uf_destino char(2) not null,
  area_remota boolean not null default false,
  data_compra date not null,
  prazo_entrega date not null,
  data_entrega date,
  status text not null check (status in ('em_separacao', 'em_transito', 'atrasado', 'entregue', 'extraviado')),
  transportadora text not null,
  codigo_rastreio text,
  valor_total numeric(10,2) not null
);
create index pedidos_email_idx on public.pedidos (lower(email_cliente));

-- 4. Base de conhecimento (formato esperado pelo nó Supabase Vector Store do n8n)
-- gemini-embedding-001 devolve vetores de 3072 posições (conferido em 19/10/2026).
-- Sem índice vetorial: com poucas dezenas de trechos a busca completa é rápida,
-- e índices do pgvector para o tipo vector aceitam no máximo 2000 posições.
create table public.documentos (
  id bigserial primary key,
  content text not null,
  metadata jsonb not null default '{}'::jsonb,
  embedding extensions.vector(3072) not null
);
create index documentos_metadata_idx on public.documentos using gin (metadata);

-- 5. Controle da indexação: guarda o hash de cada documento para só reindexar o que mudou
create table public.documentos_indice (
  documento text primary key,
  nivel text not null check (nivel in ('plataforma', 'vendedor')),
  vendedor_id text references public.vendedores(id),
  hash text not null,
  trechos int not null,
  indexado_em timestamptz not null default now()
);

-- 6. Atendimentos: registra passagens para humano e trava o robô na conversa transferida
create table public.atendimentos (
  id bigserial primary key,
  session_id text not null unique,
  status text not null default 'bot' check (status in ('bot', 'transferido', 'encerrado')),
  motivo text,
  resumo text,
  numero_pedido text,
  notificado boolean not null default false,
  criado_em timestamptz not null default now(),
  transferido_em timestamptz
);

-- 7. Memória das conversas (mesmo formato que o nó Postgres Chat Memory cria)
create table public.n8n_chat_histories (
  id serial primary key,
  session_id varchar(255) not null,
  message jsonb not null,
  criado_em timestamptz not null default now()
);
create index n8n_chat_histories_session_idx on public.n8n_chat_histories (session_id);

-- 8. Busca de políticas
-- Sempre traz as regras da plataforma. Só traz regras de loja quando o filtro
-- informa o vendedor_id, que vem do pedido conferido. Sem pedido, nenhuma regra de loja.
create or replace function public.buscar_politicas (
  query_embedding extensions.vector(3072),
  match_count int default 6,
  filter jsonb default '{}'::jsonb
)
returns table (id bigint, content text, metadata jsonb, similarity float)
language sql stable
set search_path = ''
as $$
  select d.id, d.content, d.metadata,
         1 - (d.embedding operator(extensions.<=>) query_embedding) as similarity
  from public.documentos d
  where d.metadata->>'nivel' = 'plataforma'
     or (filter ? 'vendedor_id' and d.metadata->>'vendedor_id' = filter->>'vendedor_id')
  order by d.embedding operator(extensions.<=>) query_embedding
  limit match_count;
$$;

-- 9. Consulta de pedido com conferência de número + email (LGPD)
-- Devolve só os campos necessários ao atendimento. Se número e email não conferem,
-- devolve vazio, sem dizer se o pedido existe.
create or replace function public.consultar_pedido (p_numero text, p_email text)
returns table (
  numero_pedido text, nome_cliente text, vendedor_id text, vendedor_nome text,
  produto text, origem_estoque text, uf_destino char(2), area_remota boolean,
  data_compra date, prazo_entrega date, data_entrega date, status text,
  transportadora text, codigo_rastreio text
)
language sql stable
set search_path = ''
as $$
  select p.numero_pedido, p.nome_cliente, p.vendedor_id, v.nome,
         p.produto, p.origem_estoque, p.uf_destino, p.area_remota,
         p.data_compra, p.prazo_entrega, p.data_entrega, p.status,
         p.transportadora, p.codigo_rastreio
  from public.pedidos p
  join public.vendedores v on v.id = p.vendedor_id
  where p.numero_pedido = upper(trim(p_numero))
    and lower(p.email_cliente) = lower(trim(p_email));
$$;

-- 10. Segurança: RLS ligado em tudo e sem políticas.
-- Só o n8n acessa, com a chave service_role (Supabase) e o usuário postgres (memória),
-- que ignoram o RLS. Visitantes com a chave pública não leem nada.
alter table public.vendedores enable row level security;
alter table public.pedidos enable row level security;
alter table public.documentos enable row level security;
alter table public.documentos_indice enable row level security;
alter table public.atendimentos enable row level security;
alter table public.n8n_chat_histories enable row level security;

revoke execute on function public.buscar_politicas(extensions.vector, int, jsonb) from public, anon, authenticated;
revoke execute on function public.consultar_pedido(text, text) from public, anon, authenticated;
grant execute on function public.buscar_politicas(extensions.vector, int, jsonb) to service_role;
grant execute on function public.consultar_pedido(text, text) to service_role;
