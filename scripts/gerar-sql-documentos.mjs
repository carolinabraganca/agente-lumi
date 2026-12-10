// Lê os documentos .md de data/documentos e gera sql/04_documentos_fonte.sql,
// que copia o texto de cada documento para a tabela documentos_fonte no Supabase.
// Uso: node scripts/gerar-sql-documentos.mjs
import { readFileSync, readdirSync, writeFileSync, statSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const raiz = join(dirname(fileURLToPath(import.meta.url)), '..');
const pasta = join(raiz, 'data', 'documentos');

function listar(dir) {
  return readdirSync(dir).flatMap((nome) => {
    const caminho = join(dir, nome);
    return statSync(caminho).isDirectory() ? listar(caminho) : nome.endsWith('.md') ? [caminho] : [];
  });
}

function lerDocumento(caminho) {
  const texto = readFileSync(caminho, 'utf8').replace(/\r\n/g, '\n');
  const m = texto.match(/^---\n([\s\S]*?)\n---\n([\s\S]*)$/);
  if (!m) throw new Error(`Cabeçalho ausente em ${caminho}`);
  const meta = Object.fromEntries(
    m[1].split('\n').map((linha) => {
      const i = linha.indexOf(':');
      return [linha.slice(0, i).trim(), linha.slice(i + 1).trim()];
    })
  );
  for (const campo of ['id', 'documento', 'nivel']) {
    if (!meta[campo]) throw new Error(`Campo "${campo}" vazio em ${caminho}`);
  }
  return { ...meta, conteudo: m[2].trim() };
}

const literal = (v) => (v ? `'${v.replace(/'/g, "''")}'` : 'null');
const docs = listar(pasta).sort().map(lerDocumento);

const valores = docs
  .map((d) => {
    if (d.conteudo.includes('$doc$')) throw new Error(`Texto proibido em ${d.id}`);
    return `(${literal(d.id)}, ${literal(d.documento)}, ${literal(d.nivel)}, ${literal(d.vendedor_id)}, $doc$${d.conteudo}$doc$)`;
  })
  .join(',\n');

const sql = `-- Gerado por scripts/gerar-sql-documentos.mjs. Não editar à mão: edite os .md e gere de novo.
insert into public.documentos_fonte (documento_id, documento, nivel, vendedor_id, conteudo) values
${valores}
on conflict (documento_id) do update set
  documento = excluded.documento,
  nivel = excluded.nivel,
  vendedor_id = excluded.vendedor_id,
  conteudo = excluded.conteudo,
  atualizado_em = now()
where documentos_fonte.conteudo is distinct from excluded.conteudo
   or documentos_fonte.documento is distinct from excluded.documento;

-- Documentos que saíram da pasta também saem da tabela
delete from public.documentos_fonte
where documento_id not in (${docs.map((d) => literal(d.id)).join(', ')});
`;

writeFileSync(join(raiz, 'sql', '04_documentos_fonte.sql'), sql, 'utf8');
console.log(`${docs.length} documentos -> sql/04_documentos_fonte.sql`);
