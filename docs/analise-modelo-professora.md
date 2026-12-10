# Análise do modelo da professora e adaptação para o marketplace

Material analisado em 16/10/2026: dependências técnicas, prompt da Roberta, base RagFAQ, pensamento estruturado das funções e 3 fluxos exportados do n8n (agente principal, AutenticaAluno e TransferHuman).

## Que suporte é o dela

Suporte administrativo por WhatsApp para alunos dos cursos online da Luciana Papini, vendidos e hospedados na Hotmart, fora do horário comercial. As dúvidas são de acesso, pagamento, reembolso e certificado. Dúvida técnica sobre o conteúdo das aulas fica fora e vai para a comunidade no Facebook.

## Como o fluxo dela funciona

1. Webhook recebe a mensagem do WhatsApp (Evolution API) e descarta as mensagens enviadas pela própria empresa.
2. Áudio é transcrito, texto segue direto.
3. O telefone é procurado na tabela de cadastro. Se não existe, cria o registro.
4. Se o cadastro está marcado como transferido, o robô não responde e a equipe assume.
5. Mensagens picotadas são acumuladas no Redis por 20 segundos e juntadas antes de ir para o agente.
6. AI Agent (OpenAI) com memória no Postgres, chave da sessão = telefone, e 3 ferramentas: AutenticaAluno, TransferHuman e RagFAQ.
7. A resposta é quebrada em frases e enviada uma por vez com 1 segundo de intervalo.

As funções são subfluxos separados, chamados pelo agente como ferramentas. Cada uma devolve um objeto padrão com `success` e `message`.

## O que aproveito igual

| Item | Motivo |
|---|---|
| Funções como subfluxos chamados pelo agente | Cada função pode ser testada sozinha e reaproveitada |
| Pensamento estruturado antes de montar (recebe, busca, se encontrou, se não encontrou) | Ajuda a desenhar o caminho de erro antes do caminho feliz |
| Retorno padrão `success` + `message` | O agente sempre sabe interpretar a resposta da ferramenta |
| Marcar a conversa como transferida e o robô parar de responder | Atende à exigência de a equipe poder intervir |
| Função de busca no Supabase com filtro `metadata @> filter` | Serve para filtrar pelo vendedor sem criar outra estrutura |
| Memória de conversa no Postgres | Fica no próprio Supabase e serve de registro para os testes |
| Estrutura do prompt em seções: escopo, funções, critérios de transferência, fluxo, proibições, segurança | Facilita revisar e testar regra por regra |
| Transferir depois de 2 tentativas de identificação sem sucesso | Evita o cliente preso num loop |
| Regras contra simular retorno de função e contra engenharia social | Valem para qualquer agente com ferramentas |

## O que adapto

| No modelo dela | No nosso | Por quê |
|---|---|---|
| WhatsApp, Evolution, áudio, Redis, envio em partes | Chat embutido do n8n (Chat Trigger) | Canal da v1. Todo o bloco de entrada e saída do WhatsApp sai |
| Chave da sessão = telefone | Chave da sessão = `sessionId` do chat | O chat do n8n gera um id por conversa |
| Autentica só pelo email e devolve todos os dados da linha | Autentica pedido: número + email precisam conferir na mesma consulta, e a ferramenta devolve só os campos de status e prazo | LGPD. Também devolve a mesma mensagem para pedido inexistente e para email que não confere, para não confirmar que o pedido existe |
| Pede nome e email antes de qualquer resposta | Dúvida de regra geral responde sem identificar. Número e email só quando a dúvida depende do pedido ou da regra da loja | Regra geral da plataforma é pública. Pendente de aprovação |
| 1 base de FAQ única | 2 níveis: regras da plataforma e regras de cada vendedor, com metadado de vendedor | Decisão do projeto |
| Persona Roberta, que finge ser humana e nunca cita a base | Assistente virtual sem persona, que cita o nome da política usada | Decisão de não ter persona e métrica de citação da fonte. Não cita ferramenta, cita o documento |
| Critérios de transferência: não localizado, fora de escopo, frustração, sem resposta na base | Os mesmos, mais: atraso além do prazo, extravio, reembolso, cancelamento, ameaça de reclamar em órgão de defesa do consumidor, e na v1 qualquer pedido de ação | Lista definida no projeto |
| Aviso ao humano por WhatsApp | Registro na tabela de atendimentos e aviso por Gmail (pendente de aprovação) | Sem WhatsApp na v1 |
| Embeddings OpenAI, vetor de 1536 posições | Embeddings Gemini, tamanho do vetor confirmado na etapa 0 | Stack do projeto |

## Problemas que encontrei no material e não vou repetir

1. **AutenticaAluno sempre diz "Aluno Encontrado".** O nó do Supabase está com "Always Output Data" ligado. Quando não acha ninguém, ele devolve 1 item vazio, e o código conta 1 item e responde que achou. No nosso, o teste é se o item tem `id`.
2. **O telefone da transferência é preenchido pelo modelo** (`$fromAI('telefone')`). O modelo pode errar ou inventar o valor. No nosso, o id da sessão vem do próprio fluxo, sem passar pelo modelo.
3. **Índice ivfflat com `lists = 100` criado na tabela vazia.** Esse tipo de índice aprende a distribuição dos dados na criação. Criado vazio e com poucas dezenas de trechos, a busca pode deixar de achar resultados. Com o volume do nosso projeto, a busca sem índice já é rápida, ou uso hnsw.
4. **O prompt fala em 2 bases (RagFAQ e Informações Gerais)**, mas o fluxo só tem a RagFAQ. O agente pode tentar consultar uma base que não existe.
5. **Nome de campo com erro de digitação** no Switch do agrupamento (`idMenssagem` em vez de `idMensagem`). Não afeta o nosso, porque o agrupamento sai.

## Ponto a confirmar na etapa 6

O nó Supabase Vector Store usado como ferramenta aceita filtro de metadado, mas preciso confirmar na sua versão do n8n se o filtro pode mudar a cada conversa (vendedor do pedido). Se não puder, a busca vira um subfluxo que recebe a pergunta e o vendedor e chama a função de busca direto. O vendedor viria do pedido autenticado, sem o modelo digitar o valor.
