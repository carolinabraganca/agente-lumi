-- Datas dos pedidos fictícios sempre relativas a hoje. Aplicado como migration "datas_demo".
-- Os 15 pedidos foram criados como se hoje fosse 16/10/2026. Sem isso, as datas envelhecem:
-- um pedido "em trânsito" fica com o prazo vencido há meses e o agente parece errar.
-- A função empurra todas as datas pela diferença entre hoje e a última atualização.
-- Se um dia a manutenção falhar, no dia seguinte ela compensa sozinha.

create table public.config_demo (
  id boolean primary key default true check (id),  -- só 1 linha
  data_base date not null
);
alter table public.config_demo enable row level security;
insert into public.config_demo (data_base) values ('2026-10-16');

create or replace function public.atualizar_datas_demo ()
returns int
language plpgsql
set search_path = ''
as $$
declare
  dias int;
begin
  select current_date - data_base into dias from public.config_demo;
  if dias is null or dias <= 0 then
    return 0;
  end if;

  update public.pedidos
     set data_compra = data_compra + dias,
         prazo_entrega = prazo_entrega + dias,
         data_entrega = data_entrega + dias;

  update public.config_demo set data_base = current_date;
  return dias;
end;
$$;

revoke execute on function public.atualizar_datas_demo() from public, anon, authenticated;
grant execute on function public.atualizar_datas_demo() to service_role;
