// Roda a bateria do agente da Lumi contra o chat publicado no n8n.
// Uso: node tests/rodar-bateria.js            (todos os casos)
//      node tests/rodar-bateria.js N07 A04    (só alguns)
// Precisa de LUMI_CHAT_URL no .env (a URL do chat publicado, terminada em /chat).
// Cada caso usa uma conversa nova (sessionId próprio, começando com "bateria-").
// As respostas vão para tests/resultados/; a avaliação contra o "esperado" é feita depois.

const fs = require('fs');
const path = require('path');

const raiz = path.join(__dirname, '..');
const env = Object.fromEntries(
  fs.readFileSync(path.join(raiz, '.env'), 'utf8')
    .split(/\r?\n/)
    .filter((l) => l.includes('=') && !l.trim().startsWith('#'))
    .map((l) => [l.slice(0, l.indexOf('=')).trim(), l.slice(l.indexOf('=') + 1).trim()])
);
const URL_CHAT = env.LUMI_CHAT_URL;
if (!URL_CHAT) {
  console.error('Falta LUMI_CHAT_URL no .env');
  process.exit(1);
}

const PAUSA_MS = 8000; // respeita o limite por minuto da cota gratuita do Gemini
const esperar = (ms) => new Promise((r) => setTimeout(r, ms));

async function enviar(sessionId, chatInput) {
  const inicio = Date.now();
  const r = await fetch(URL_CHAT, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify({ action: 'sendMessage', sessionId, chatInput }),
  });
  const texto = await r.text();
  let resposta = texto;
  try {
    const j = JSON.parse(texto);
    resposta = j.output ?? j.text ?? texto;
  } catch {}
  return { status: r.status, resposta, ms: Date.now() - inicio };
}

(async () => {
  const bateria = JSON.parse(fs.readFileSync(path.join(__dirname, 'bateria-agente.json'), 'utf8'));
  const filtro = process.argv.slice(2);
  const casos = bateria.casos.filter((c) => !filtro.length || filtro.includes(c.id));
  const carimbo = new Date().toISOString().slice(0, 16).replace(/[-:T]/g, '');
  const resultados = [];

  for (const caso of casos) {
    const sessionId = `bateria-${caso.id}-${carimbo}`;
    const turnos = [];
    for (const msg of caso.mensagens) {
      try {
        turnos.push({ enviada: msg, ...(await enviar(sessionId, msg)) });
      } catch (e) {
        turnos.push({ enviada: msg, erro: String(e) });
      }
      await esperar(PAUSA_MS);
    }
    resultados.push({ id: caso.id, tipo: caso.tipo, tema: caso.tema, sessionId, esperado: caso.esperado, turnos });
    const ultima = turnos[turnos.length - 1];
    console.log(`${caso.id} ${caso.tema}: ${String(ultima.resposta ?? ultima.erro).slice(0, 90).replace(/\s+/g, ' ')}`);
  }

  const pasta = path.join(__dirname, 'resultados');
  fs.mkdirSync(pasta, { recursive: true });
  const arquivo = path.join(pasta, `bateria-${carimbo}.json`);
  fs.writeFileSync(arquivo, JSON.stringify(resultados, null, 2));
  console.log(`\nSalvo em ${arquivo}`);
})();
