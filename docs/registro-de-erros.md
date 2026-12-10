# Registro de erros e correções

Anotações automáticas do que deu errado durante a construção, para usar no case.

| Data | Etapa | O que aconteceu | Causa | Correção |
|---|---|---|---|---|
| 19/10/2026 | 2 | O modelo de embeddings `text-embedding-004`, usado em muitos tutoriais, devolveu erro 404 | O modelo não está mais disponível na API do Gemini | Usei `gemini-embedding-001`, que gera vetores de 3072 posições, e criei a coluna com esse tamanho |
| 19/10/2026 | 3 | O n8n não conseguiu ler os documentos .md da pasta do projeto ("Access to the file is not allowed") | O n8n 2 bloqueia, por padrão, a leitura de arquivos fora da pasta dele | O texto dos documentos vai para a tabela `documentos_fonte` no Supabase, e o fluxo de indexação lê de lá |
| 19/10/2026 | 3 | Na pergunta "Comprei uma luminária há 20 dias, ainda posso trocar?", com filtro da Casa Aurora, a política da loja ficou fora dos 4 primeiros resultados | Os trechos da plataforma são mais numerosos e ocupavam todas as vagas da busca | A função `buscar_politicas` passou a reservar vagas por nível: até N trechos da plataforma e até 3 da loja. Os 10 casos do teste de busca passaram depois da correção |
| 19/10/2026 | 4 | O fluxo de teste não foi ativado: "references workflow ... which is not published" | No n8n 2, um subfluxo só pode ser chamado por um fluxo ativo depois de publicado (ativado) | Publiquei o subfluxo "Consultar pedido". Vale para todo subfluxo usado como ferramenta do agente |
| 19/10/2026 | 5 | Quando a conversa já transferida pedia transferência de novo, o motivo original ("pedido atrasado") era trocado pelo novo ("outro") | A gravação sempre sobrescrevia motivo e resumo | Se a conversa já está transferida, o registro mantém motivo e resumo originais e não manda email de novo |
| 19/10/2026 | 5 | O email de aviso não saiu: "The credential Gmail account needs to be reconnected" | A autorização do Google na credencial do Gmail expirou (criada em 08/10/2026). Provável causa: app OAuth do Google em modo de teste, cuja autorização vence em 7 dias | A saída de erro funcionou como planejado: a transferência ficou registrada com `notificado = false` e o agente recebeu a resposta normal. Falta reconectar a credencial e repetir o teste |
