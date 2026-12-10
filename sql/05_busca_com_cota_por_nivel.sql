-- Correção encontrada no teste de busca de 19/10/2026. Aplicado como migration "busca_com_cota_por_nivel".
--
-- Problema: com uma lista única ordenada por semelhança, os trechos da plataforma
-- (mais numerosos) ocupavam todas as vagas. Na pergunta "Comprei uma luminária há
-- 20 dias, ainda posso trocar?" com filtro da Casa Aurora, a política da loja (30 dias)
-- ficou fora do top 4, e o agente responderia só com a regra geral de 7 dias.
--
-- Correção: a busca reserva vagas por nível. Traz até match_count trechos da
-- plataforma e, quando há vendedor no filtro, até 3 trechos da loja.

create or replace function public.buscar_politicas (
  query_embedding extensions.vector(3072),
  match_count int default 6,
  filter jsonb default '{}'::jsonb
)
returns table (id bigint, content text, metadata jsonb, similarity float)
language sql stable
set search_path = ''
as $$
  with plataforma as (
    select d.id, d.content, d.metadata,
           1 - (d.embedding operator(extensions.<=>) query_embedding) as similarity
    from public.documentos d
    where d.metadata->>'nivel' = 'plataforma'
    order by d.embedding operator(extensions.<=>) query_embedding
    limit match_count
  ),
  loja as (
    select d.id, d.content, d.metadata,
           1 - (d.embedding operator(extensions.<=>) query_embedding) as similarity
    from public.documentos d
    where filter ? 'vendedor_id'
      and d.metadata->>'nivel' = 'vendedor'
      and d.metadata->>'vendedor_id' = filter->>'vendedor_id'
    order by d.embedding operator(extensions.<=>) query_embedding
    limit 3
  )
  select * from (select * from plataforma union all select * from loja) r
  order by r.similarity desc;
$$;

revoke execute on function public.buscar_politicas(extensions.vector, int, jsonb) from public, anon, authenticated;
grant execute on function public.buscar_politicas(extensions.vector, int, jsonb) to service_role;
