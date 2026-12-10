-- Dados fictícios aprovados na etapa 1 (data/proposta-dados-ficticios.md).
-- Emails no domínio example.com, reservado para exemplos.

insert into public.vendedores (id, nome, categoria, origem_envio) values
('casa-aurora',    'Casa Aurora',      'Casa e decoração',      'Estoque do vendedor, Belo Horizonte (MG)'),
('volt',           'Volt Eletrônicos', 'Eletrônicos',           'Estoque Lumi, Cajamar (SP)'),
('atelie-sereno',  'Ateliê Sereno',    'Moda',                  'Estoque do vendedor, Curitiba (PR)'),
('papelaria-grao', 'Papelaria Grão',   'Papelaria e presentes', 'Estoque do vendedor, Porto Alegre (RS)');

insert into public.pedidos
(numero_pedido, email_cliente, nome_cliente, vendedor_id, produto, origem_estoque, uf_destino, area_remota, data_compra, prazo_entrega, data_entrega, status, transportadora, codigo_rastreio, valor_total) values
('PL-10001', 'ana.ribeiro@example.com',   'Ana',     'volt',           'Fone Bluetooth X2',      'plataforma', 'SP', false, '2026-10-14', '2026-10-17', null,         'em_separacao', 'Lumi Envios',           null,         189.90),
('PL-10002', 'bruno.matos@example.com',   'Bruno',   'casa-aurora',    'Jogo de cama casal',     'vendedor',   'MG', false, '2026-10-08', '2026-10-17', null,         'em_transito',  'Rota Certa Transportes', 'RC00010002', 249.00),
('PL-10003', 'carla.nunes@example.com',   'Carla',   'atelie-sereno',  'Vestido midi',           'vendedor',   'AM', false, '2026-10-01', '2026-10-22', null,         'em_transito',  'Rota Certa Transportes', 'RC00010003', 219.90),
('PL-10004', 'diego.alves@example.com',   'Diego',   'volt',           'Carregador portátil',    'plataforma', 'BA', false, '2026-09-30', '2026-10-08', null,         'atrasado',     'Lumi Envios',           'LUMI0010004', 129.90),
('PL-10005', 'elisa.prado@example.com',   'Elisa',   'papelaria-grao', 'Kit cadernos',           'vendedor',   'RS', false, '2026-09-22', '2026-10-03', null,         'extraviado',   'Correios',              'PG00010005',  89.90),
('PL-10006', 'fabio.lima@example.com',    'Fábio',   'volt',           'Smartwatch Fit',         'plataforma', 'RJ', false, '2026-10-06', '2026-10-09', '2026-10-09', 'entregue',     'Lumi Envios',           'LUMI0010006', 599.00),
('PL-10007', 'gustavo.reis@example.com',  'Gustavo', 'casa-aurora',    'Cortina sob medida',     'vendedor',   'SP', false, '2026-09-25', '2026-10-06', '2026-10-03', 'entregue',     'Rota Certa Transportes', 'RC00010007', 459.00),
('PL-10008', 'helena.costa@example.com',  'Helena',  'atelie-sereno',  'Biquíni',                'vendedor',   'SC', false, '2026-10-05', '2026-10-13', '2026-10-11', 'entregue',     'Rota Certa Transportes', 'RC00010008', 159.90),
('PL-10009', 'igor.santos@example.com',   'Igor',    'atelie-sereno',  'Calça jeans (promoção)', 'vendedor',   'PR', false, '2026-09-18', '2026-09-26', '2026-09-25', 'entregue',     'Rota Certa Transportes', 'RC00010009', 119.90),
('PL-10010', 'julia.ferraz@example.com',  'Júlia',   'casa-aurora',    'Luminária de mesa',      'vendedor',   'MG', false, '2026-09-12', '2026-09-22', '2026-09-20', 'entregue',     'Rota Certa Transportes', 'RC00010010', 179.00),
('PL-10011', 'ana.ribeiro@example.com',   'Ana',     'papelaria-grao', 'Agenda 2027',            'vendedor',   'PE', false, '2026-10-07', '2026-10-23', null,         'em_transito',  'Correios',              'PG00010011',  69.90),
('PL-10012', 'lucas.moreira@example.com', 'Lucas',   'volt',           'Notebook Pro 14',        'plataforma', 'DF', false, '2026-08-25', '2026-09-01', '2026-09-01', 'entregue',     'Lumi Envios',           'LUMI0010012', 4899.00),
('PL-10013', 'marina.teles@example.com',  'Marina',  'casa-aurora',    'Vaso de cerâmica',       'vendedor',   'PA', true,  '2026-10-02', '2026-10-30', null,         'em_transito',  'Rota Certa Transportes', 'RC00010013', 139.00),
('PL-10014', 'nelson.vieira@example.com', 'Nelson',  'atelie-sereno',  'Camisa de linho',        'vendedor',   'SC', false, '2026-09-26', '2026-10-07', null,         'atrasado',     'Rota Certa Transportes', 'RC00010014', 199.90),
('PL-10015', 'olga.pires@example.com',    'Olga',    'volt',           'Mouse sem fio',          'plataforma', 'GO', false, '2026-10-15', '2026-10-21', null,         'em_separacao', 'Lumi Envios',           null,          99.90);
