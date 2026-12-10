-- Etapa 4: registro das consultas de pedido. Aplicado como migration "registro_consultas".
--
-- consultas_pedido: cada tentativa de consulta fica registrada. Serve para
--   1. contar falhas por conversa e passar para humano depois de 2 tentativas sem sucesso;
--   2. medir, na bateria de testes, se o agente consultou o pedido certo.
--   O email não é gravado (LGPD: só o necessário).
--
-- atendimentos.vendedor_id: depois de uma consulta bem-sucedida, a conversa guarda
--   o pedido e a loja. A busca de políticas lê a loja daqui, e não do texto do modelo.

create table public.consultas_pedido (
  id bigserial primary key,
  session_id text not null,
  numero_informado text,
  sucesso boolean not null,
  motivo text not null check (motivo in ('encontrado', 'nao_confere', 'formato_invalido', 'erro_sistema')),
  criado_em timestamptz not null default now()
);
create index consultas_pedido_session_idx on public.consultas_pedido (session_id);
alter table public.consultas_pedido enable row level security;

alter table public.atendimentos add column vendedor_id text references public.vendedores(id);
