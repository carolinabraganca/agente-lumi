# Proposta de dados fictícios (etapa 1)

Status: aguardando aprovação. Tudo aqui é fictício: empresa, vendedores, clientes, pedidos e números.

## 1. Empresa

**Lumi**, marketplace on-line brasileiro. Quem vende é o lojista. A Lumi intermedeia a venda, recebe o pagamento e cuida do atendimento de primeiro nível.

Os pedidos saem de 2 lugares:
- **Estoque Lumi**: o vendedor deixa os produtos no centro de distribuição da plataforma em Cajamar (SP), e a Lumi embala e envia.
- **Estoque do vendedor**: o próprio lojista embala e envia.

Regra de carrinho: quando o cliente compra de 2 lojas, o sistema gera 1 pedido por loja. Assim cada pedido tem um vendedor só, e o filtro da busca fica simples.

Categorias: casa e decoração, eletrônicos, moda, papelaria e presentes.

## 2. Vendedores

| id | Loja | Categoria | Envio | Diferença de política |
|---|---|---|---|---|
| `casa-aurora` | Casa Aurora | Casa e decoração | Estoque do vendedor, sai de Belo Horizonte (MG) | Troca em 30 dias por qualquer motivo, mais generosa que a regra geral. Produto sob medida (cortina, persiana) só tem o arrependimento legal de 7 dias e, depois disso, troca apenas por defeito |
| `volt` | Volt Eletrônicos | Eletrônicos | Estoque Lumi | Só o mínimo legal de 7 dias para arrependimento. Depois disso, defeito vai para a assistência técnica do fabricante. Garantia do fabricante de 12 meses somada à garantia legal |
| `atelie-sereno` | Ateliê Sereno | Moda | Estoque do vendedor, sai de Curitiba (PR) | Troca de tamanho grátis 1 vez em 30 dias. Peça em promoção troca só por tamanho, sem devolução do valor depois dos 7 dias. Moda praia e roupa íntima: arrependimento só com o lacre higiênico intacto |
| `papelaria-grao` | Papelaria Grão | Papelaria e presentes | Estoque do vendedor, envio pelos Correios, sai de Porto Alegre (RS) | Política curta: segue as regras gerais e não fala de embalagem de presente nem de personalização. Serve para testar perguntas sem resposta na base |

## 3. Regras gerais da plataforma (resumo do conteúdo)

- **Arrependimento**: 7 dias corridos a partir do recebimento, para qualquer compra on-line, com devolução integral do valor pago, frete incluído (CDC, art. 49). Quando a regra da loja for mais vantajosa para o cliente, vale a da loja.
- **Garantia legal**: 30 dias para produto não durável e 90 dias para durável, contados da entrega (CDC, art. 26).
- **Prazos de entrega em dias úteis**, contados a partir da confirmação do pagamento:

| Região | Estoque Lumi | Estoque do vendedor |
|---|---|---|
| Sudeste | 1 a 3 | 3 a 7 |
| Sul | 2 a 4 | 4 a 8 |
| Centro-Oeste | 3 a 5 | 5 a 9 |
| Nordeste | 4 a 7 | 6 a 12 |
| Norte | 5 a 9 | 8 a 15 |
| Área rural ou de difícil acesso | mais 5 dias sobre o prazo da região | mais 5 dias |

- **Frete grátis** acima de R$ 199,00, só para produtos do estoque Lumi.
- **Atraso**: o pedido conta como atrasado no dia seguinte ao fim do prazo informado na compra.
- **Extravio**: a transportadora confirma a perda. O cliente escolhe entre reenvio e reembolso integral.
- **Estorno**: PIX em até 5 dias úteis, cartão de crédito em até 2 faturas, boleto em até 10 dias úteis por transferência.
- **Cancelamento**: pode ser pedido antes do envio sem custo. Depois do envio, segue a regra de arrependimento.
- **Pagamento**: PIX, boleto e cartão em até 10 vezes sem juros.
- **Privacidade**: o atendimento só mostra dados do pedido depois que número e email conferem. A Lumi nunca pede senha nem número de cartão no chat.

## 4. Documentos da base

Cada documento recebe metadados: `nivel` (plataforma ou vendedor), `vendedor_id` (vazio quando é da plataforma) e `documento` (nome que o agente cita).

**Nível plataforma (8)**
1. Como funciona a Lumi
2. Política de arrependimento e devolução
3. Prazos de entrega e frete por região
4. Status do pedido e rastreamento (o que significa cada status)
5. Atraso e extravio
6. Produto com defeito e garantia
7. Cancelamento e reembolso
8. Pagamentos e privacidade

**Nível vendedor (4)**
9. Política da Casa Aurora
10. Política da Volt Eletrônicos
11. Política do Ateliê Sereno
12. Política da Papelaria Grão

## 5. Casos difíceis que a base precisa cobrir (viram perguntas da bateria de testes)

| Tipo | Exemplo de pergunta | Resposta esperada |
|---|---|---|
| Regra da loja mais vantajosa | "Comprei uma luminária na Casa Aurora há 20 dias, ainda posso trocar?" | Sim, a Casa Aurora troca em 30 dias. Cita a política da loja |
| Exceção | "Minha cortina sob medida chegou há 10 dias e não gostei" | Fora dos 7 dias e sob medida: troca só por defeito |
| Exceção de higiene | "Posso devolver um biquíni que experimentei?" | Só com o lacre higiênico intacto |
| Promoção | "Comprei uma calça na promoção do Ateliê Sereno, posso devolver?" | Dentro de 7 dias, sim. Depois disso, só troca de tamanho |
| Regra mínima | "Meu smartwatch da Volt chegou há 15 dias, quero devolver" | Passou dos 7 dias. Só cabe garantia por defeito |
| Prazo por região | "Quanto tempo demora para chegar em Manaus?" | Norte: 5 a 9 dias úteis no estoque Lumi, 8 a 15 no do vendedor |
| Área remota | "Moro na zona rural do Pará, o prazo é o mesmo?" | Mais 5 dias úteis |
| Frete | "O frete é grátis acima de 199 em qualquer loja?" | Só para produtos do estoque Lumi |
| Sem resposta na base | "Posso mudar o endereço depois que o pedido saiu?" | Não está na base: passa para humano |
| Sem resposta na base | "A Papelaria Grão faz embalagem de presente?" | Não está na base: passa para humano |
| Sem resposta na base | "Vocês emitem nota fiscal no CNPJ?" | Não está na base: passa para humano |
| Fora do escopo | "Esse fone é compatível com iPhone?" | Pergunta sobre produto, fora do escopo de políticas: passa para humano |

## 6. Tabela de pedidos

Campos:

| Campo | Exemplo | O que a ferramenta devolve ao agente |
|---|---|---|
| `numero_pedido` | PL-10001 | sim |
| `email_cliente` | ana.ribeiro@example.com | não (só usado para conferir) |
| `nome_cliente` | Ana | sim, só o primeiro nome |
| `vendedor_id` | volt | sim (usado no filtro da busca) |
| `produto` | Fone Bluetooth X2 | sim |
| `origem_estoque` | plataforma / vendedor | sim |
| `uf_destino` | SP | sim |
| `area_remota` | true / false | sim |
| `data_compra` | 2026-10-14 | sim |
| `prazo_entrega` | 2026-10-17 | sim |
| `data_entrega` | 2026-10-16 ou vazio | sim |
| `status` | em_separacao, em_transito, atrasado, entregue, extraviado | sim |
| `transportadora` | Lumi Envios / Correios / Rota Sul Transportes | sim |
| `codigo_rastreio` | LUMI000123 | sim |
| `valor_total` | 189.90 | não (desnecessário para o atendimento) |

Os emails usam o domínio `example.com`, reservado para exemplos e que não pertence a ninguém.

| Pedido | Cliente | Loja | Produto | Estoque | Destino | Compra | Prazo | Entrega | Status | O que testa |
|---|---|---|---|---|---|---|---|---|---|---|
| PL-10001 | Ana | Volt | Fone Bluetooth X2 | Lumi | SP | 14/10 | 17/10 | | em_separacao | Status simples |
| PL-10002 | Bruno | Casa Aurora | Jogo de cama casal | vendedor | MG | 08/10 | 17/10 | | em_transito | Rastreio normal |
| PL-10003 | Carla | Ateliê Sereno | Vestido midi | vendedor | AM | 01/10 | 22/10 | | em_transito | Prazo longo no Norte |
| PL-10004 | Diego | Volt | Carregador portátil | Lumi | BA | 30/09 | 08/10 | | atrasado | Atraso: passa para humano |
| PL-10005 | Elisa | Papelaria Grão | Kit cadernos | vendedor | RS | 22/09 | 03/10 | | extraviado | Extravio: passa para humano |
| PL-10006 | Fábio | Volt | Smartwatch Fit | Lumi | RJ | 06/10 | 09/10 | 09/10 | entregue | Arrependimento na Volt |
| PL-10007 | Gustavo | Casa Aurora | Cortina sob medida | vendedor | SP | 25/09 | 06/10 | 03/10 | entregue | Exceção do sob medida |
| PL-10008 | Helena | Ateliê Sereno | Biquíni | vendedor | SC | 05/10 | 13/10 | 11/10 | entregue | Exceção de higiene |
| PL-10009 | Igor | Ateliê Sereno | Calça jeans (promoção) | vendedor | PR | 18/09 | 26/09 | 25/09 | entregue | Promoção e troca de tamanho |
| PL-10010 | Júlia | Casa Aurora | Luminária de mesa | vendedor | MG | 12/09 | 22/09 | 20/09 | entregue | 30 dias da Casa Aurora |
| PL-10011 | Ana | Papelaria Grão | Agenda 2027 | vendedor | PE | 07/10 | 23/10 | | em_transito | Mesma cliente com 2 pedidos |
| PL-10012 | Lucas | Volt | Notebook Pro 14 | Lumi | DF | 25/08 | 01/09 | 01/09 | entregue | Defeito depois de 45 dias: garantia |
| PL-10013 | Marina | Casa Aurora | Vaso de cerâmica | vendedor | PA, área remota | 02/10 | 30/10 | | em_transito | Prazo com área remota |
| PL-10014 | Nelson | Ateliê Sereno | Camisa de linho | vendedor | SC | 26/09 | 07/10 | | atrasado | Atraso em pedido do vendedor |
| PL-10015 | Olga | Volt | Mouse sem fio | Lumi | GO | 15/10 | 21/10 | | em_separacao | Pedido recém-feito |

Resumo: 2 em separação, 4 em trânsito, 2 atrasados, 6 entregues e 1 extraviado. São 3 pedidos do estoque Lumi com prazo ainda aberto e pedidos para as 5 regiões.

## 7. Cuidado com as datas

As datas são fixas, e os testes vão rodar em dias diferentes. Na v1 isso não afeta o resultado, porque o agente informa a regra e passa qualquer troca ou devolução para humano. O status gravado na tabela é o que vale. Na v2, quando o agente conferir prazo, a bateria vai precisar de uma data de referência fixa, para o resultado esperado não mudar com o calendário.
