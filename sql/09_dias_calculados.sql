-- Contas de dias feitas pelo banco, e não pela IA. Aplicado como migration "dias_calculados".
-- Na bateria 1, a IA errou a diferença entre duas datas (disse que 26 dias passavam de 30).
-- Agora consultar_pedido já devolve os números prontos, no fuso de Brasília.
-- Mudar as colunas de retorno exige apagar e recriar a função (e refazer as permissões).

drop function public.consultar_pedido(text, text);

create function public.consultar_pedido (p_numero text, p_email text)
returns table (
  numero_pedido text, nome_cliente text, vendedor_id text, vendedor_nome text,
  produto text, origem_estoque text, uf_destino character, area_remota boolean,
  data_compra date, prazo_entrega date, data_entrega date, status text,
  transportadora text, codigo_rastreio text,
  hoje date, dias_desde_compra int, dias_desde_entrega int, dias_ate_prazo int
)
language sql
stable
set search_path = ''
as $$
  with h as (select (now() at time zone 'America/Sao_Paulo')::date as hoje)
  select p.numero_pedido, p.nome_cliente, p.vendedor_id, v.nome,
         p.produto, p.origem_estoque, p.uf_destino, p.area_remota,
         p.data_compra, p.prazo_entrega, p.data_entrega, p.status,
         p.transportadora, p.codigo_rastreio,
         h.hoje,
         h.hoje - p.data_compra,
         h.hoje - p.data_entrega,   -- nulo se ainda não foi entregue
         p.prazo_entrega - h.hoje   -- negativo = prazo vencido
  from public.pedidos p
  join public.vendedores v on v.id = p.vendedor_id
  cross join h
  where p.numero_pedido = upper(trim(p_numero))
    and lower(p.email_cliente) = lower(trim(p_email));
$$;

revoke execute on function public.consultar_pedido(text, text) from public, anon, authenticated;
grant execute on function public.consultar_pedido(text, text) to service_role;
