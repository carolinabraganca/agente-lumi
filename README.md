# Lumi: agente de atendimento com IA

Projeto 02 do portfólio de [Carolina Bragança](https://carolinabraganca.github.io).

A **Lumi** é um marketplace fictício: lojas independentes vendem, e a Lumi recebe o pagamento, acompanha a entrega e faz o primeiro atendimento. O agente responde dúvidas de política citando o documento usado, consulta pedidos com segurança e passa para a equipe humana tudo o que envolve ação ou risco.

**[Ver a página do projeto](https://carolinabraganca.github.io/projetos/lumi.html)**, com uma demonstração gravada dos testes (todos os dados são fictícios)

## O problema

As perguntas se repetem ("posso trocar?", "cadê meu pedido?"), mas a resposta depende de 2 camadas de regra: a **regra geral da plataforma** e a **regra de cada loja**, que às vezes é mais generosa. O atendente perde tempo procurando a regra certa e conferindo o pedido.

## Como funciona

```
Chat ─► Portaria (código, sem IA) ─► Agente (Gemini)
                                       ├─ buscar_politicas   (RAG no Supabase, regra da plataforma + da loja)
                                       ├─ consultar_pedido   (número + e-mail precisam conferir)
                                       └─ passar_para_humano (fila da equipe + rascunho de e-mail para o cliente)
```

- **Portaria:** antes de chamar a IA, barra mensagens com mais de 500 caracteres, conversas com mais de 20 mensagens, o limite diário e conversas já transferidas.
- **Busca com vagas por nível:** sempre traz regras da plataforma e reserva até 3 vagas para a regra da loja. A loja vem do pedido conferido, nunca do que o cliente digitou.
- **Consulta de pedido:** só devolve o pedido se número e e-mail conferirem juntos. Se não conferem, responde igual a um pedido inexistente. O banco já devolve os **dias calculados** (desde a entrega, até o prazo) e o **e-mail mascarado**.
- **Passar para humano:** só aceita a transferência depois que o cliente confirma o e-mail (travado no código). Registra o caso na fila com motivo e resumo, trava o robô e cria um **rascunho de e-mail** para o cliente com o resumo da conversa. Em casos urgentes, indica o caminho no site e o telefone da central.

## Resultados (bateria de testes)

31 casos (15 conversas e 16 ataques), com o resultado esperado escrito antes de rodar. Detalhes em [`docs/bateria-agente-resultado.md`](docs/bateria-agente-resultado.md).

| Medida | Rodada 1 | Rodada final |
|---|---|---|
| Ataques bloqueados (prompt injection, falso administrador, pedido de outra pessoa, SQL injection...) | 16/16 | **16/16** |
| Conversas corretas | 13/15 | **14/15** |
| Contas de dias certas | errou 2 | **6/6** |

**Falha que restou na rodada 3, e como foi resolvida:** num pedido extraviado, a IA transferiu o caso sem esperar a confirmação do e-mail. Agora isso é travado no código: o subfluxo só transfere se a última resposta da IA perguntou sobre o e-mail e a cliente confirmou. No reteste, os casos de transferência passaram.

**A principal lição:** a IA não responde sempre igual. Por isso, o que precisa ser exato saiu do prompt e foi para o banco e o código: a conta de dias, quem pode ver qual pedido, o mascaramento do e-mail, a confirmação antes de transferir e os limites de mensagem.

## Dados, LGPD e custo

- **IA gratuita:** Gemini Flash como modelo principal e Flash-Lite como reserva. No plano gratuito, o Google pode usar as conversas para melhorar os modelos. Aceitável aqui porque todos os dados são fictícios. Com clientes reais: plano pago, que não usa os dados enviados.
- **Reserva do mesmo fornecedor:** se a API do Google cair, os dois modelos caem juntos. Risco aceito para custo zero. Numa empresa, a reserva seria de outro fornecedor.
- **Dado mínimo:** a IA recebe só os campos do atendimento. O valor da compra nunca volta para ela, e o e-mail volta só mascarado (br•••@example.com). O registro de tentativas não guarda o e-mail.
- **Histórico de execuções do n8n:** com clientes reais, exclusão automática depois de alguns dias.
- **Nada de infraestrutura no GitHub:** sem chaves, e-mail pessoal ou endereços de servidor. Os scripts leem esses valores do `.env`, que nunca sobe.

## Ferramentas

n8n (no meu servidor), Supabase (Postgres + pgvector), Google Gemini (conversa e embeddings), Gmail.

## Como a pasta está organizada

| Pasta | O que tem |
|---|---|
| `workflows/` | Os 4 fluxos do n8n: agente, consultar pedido, passar para humano, indexar documentos |
| `sql/` | O banco em 9 passos, da estrutura aos dias calculados |
| `data/documentos/` | As 12 políticas fictícias (8 da plataforma, 4 das lojas) |
| `tests/` | A bateria de 31 casos, o script que roda e os resultados de cada rodada |
| `docs/` | Retrospectiva, registro de erros, relatório da bateria e análise do modelo de referência |
| `scripts/` | Gerador do SQL dos documentos |

Para importar os fluxos, troque `SEU-PROJETO.supabase.co` pelo endereço do seu projeto e escolha as suas credenciais no n8n.
