-- Fila de atendimento humano (opção A, decidida em 10/12/2026).
-- Aplicado como migration "fila_atendimento".
-- O campo status continua controlando se o robô responde (bot / transferido / encerrado).
-- A fila fica num campo separado, para mexer nela nunca destravar o robô por engano.

alter table public.atendimentos
  add column email_contato text,
  add column fila_status text
    check (fila_status in ('aguardando', 'em_atendimento', 'resolvido'));

comment on column public.atendimentos.email_contato is
  'E-mail confirmado pela cliente para o retorno da equipe. Usado só neste atendimento (LGPD).';
comment on column public.atendimentos.fila_status is
  'Situação na fila humana. Nulo enquanto a conversa está com o robô.';

-- Conversas já transferidas entram na fila como aguardando
update public.atendimentos set fila_status = 'aguardando' where status = 'transferido';

-- Fila de casos esperando resposta, do mais antigo para o mais novo
create view public.fila_atendimento
with (security_invoker = true) as
select a.id, a.session_id, a.motivo, a.resumo, a.numero_pedido, v.nome as loja,
       a.email_contato, a.fila_status, a.transferido_em,
       now() - a.transferido_em as esperando_ha
from public.atendimentos a
left join public.vendedores v on v.id = a.vendedor_id
where a.fila_status in ('aguardando', 'em_atendimento')
order by a.transferido_em;
