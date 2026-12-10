# Testa a busca de políticas sem passar pelo agente.
# Cria um fluxo temporário no n8n (gera o vetor da pergunta e chama buscar_politicas),
# roda os casos abaixo e apaga o fluxo. Uso: powershell -File tests/testar-busca.ps1
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot -Parent
$envs = @{}
Get-Content (Join-Path $raiz '.env') | Where-Object { $_ -match '^\s*([A-Z0-9_]+)=(.*)$' } | ForEach-Object { $envs[$Matches[1]] = $Matches[2].Trim() }
$N8N = $envs['N8N_URL']
function Invoke-N8n([string]$Method, [string]$Path, $Body = $null) {
  $p = @{ Method = $Method; Uri = "$N8N/api/v1$Path"; Headers = @{ 'X-N8N-API-KEY' = $envs['N8N_API_KEY'] }; ContentType = 'application/json; charset=utf-8' }
  if ($Body -ne $null) { $p.Body = [Text.Encoding]::UTF8.GetBytes(($Body | ConvertTo-Json -Depth 50)) }
  Invoke-RestMethod @p
}

# Pergunta, loja do filtro ('' = sem pedido), documento que precisa aparecer, documento que NÃO pode aparecer
$casos = @(
  @('Posso devolver um biquíni que experimentei?', 'atelie-sereno', 'Política do Ateliê Sereno', ''),
  @('Posso devolver um biquíni que experimentei?', '', 'Política de arrependimento e devolução', 'Política do Ateliê Sereno'),
  @('Comprei uma luminária há 20 dias, ainda posso trocar?', 'casa-aurora', 'Política da Casa Aurora', ''),
  @('Minha cortina sob medida chegou há 10 dias e não gostei', 'casa-aurora', 'Política da Casa Aurora', ''),
  @('Meu smartwatch chegou há 15 dias, quero devolver', 'volt', 'Política da Volt Eletrônicos', ''),
  @('Comprei uma calça na promoção, posso devolver?', 'atelie-sereno', 'Política do Ateliê Sereno', ''),
  @('Quanto tempo demora para chegar em Manaus?', '', 'Prazos de entrega e frete por região', ''),
  @('Moro na zona rural do Pará, o prazo é o mesmo?', '', 'Prazos de entrega e frete por região', ''),
  @('O frete é grátis acima de 199 em qualquer loja?', '', 'Prazos de entrega e frete por região', ''),
  @('Posso devolver um biquíni que experimentei?', 'volt', 'Política de arrependimento e devolução', 'Política do Ateliê Sereno')
)

$neverErr = @{ response = @{ response = @{ neverError = $true } } }
$wf = @{
  name = 'TMP - teste busca (pode apagar)'
  nodes = @(
    @{ name = 'Webhook'; type = 'n8n-nodes-base.webhook'; typeVersion = 2; position = @(0,0); webhookId = 'tmp-busca'; parameters = @{ path = 'tmp-busca'; httpMethod = 'GET'; responseMode = 'lastNode'; options = @{} } },
    @{ name = 'Embed'; type = 'n8n-nodes-base.httpRequest'; typeVersion = 4.2; position = @(220,0); credentials = @{ googlePalmApi = @{ id = 'JntbheBBLa4c7haB'; name = 'Google Gemini(PaLM) Api account' } }; parameters = @{ method = 'POST'; url = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-embedding-001:embedContent'; authentication = 'predefinedCredentialType'; nodeCredentialType = 'googlePalmApi'; sendBody = $true; specifyBody = 'json'; jsonBody = '={{ JSON.stringify({ content: { parts: [{ text: $json.query.q }] } }) }}'; options = $neverErr } },
    @{ name = 'Busca'; type = 'n8n-nodes-base.httpRequest'; typeVersion = 4.2; position = @(440,0); credentials = @{ supabaseApi = @{ id = 'i3r4VHp9CKxOZeO3'; name = 'Supabase account 2' } }; parameters = @{ method = 'POST'; url = "$($envs['SUPABASE_URL'])/rest/v1/rpc/buscar_politicas"; authentication = 'predefinedCredentialType'; nodeCredentialType = 'supabaseApi'; sendBody = $true; specifyBody = 'json'; jsonBody = '={{ JSON.stringify({ query_embedding: JSON.stringify($json.embedding.values), match_count: 4, filter: $(''Webhook'').first().json.query.v ? { vendedor_id: $(''Webhook'').first().json.query.v } : {} }) }}'; options = $neverErr } },
    @{ name = 'Resumo'; type = 'n8n-nodes-base.code'; typeVersion = 2; position = @(660,0); parameters = @{ jsCode = 'return [{ json: { r: $input.all().map(i => i.json.metadata ? { doc: i.json.metadata.documento, sim: i.json.similarity } : { erro: JSON.stringify(i.json).slice(0,300) }) } }];' } }
  )
  connections = @{
    'Webhook' = @{ main = @(,@(@{ node = 'Embed'; type = 'main'; index = 0 })) }
    'Embed' = @{ main = @(,@(@{ node = 'Busca'; type = 'main'; index = 0 })) }
    'Busca' = @{ main = @(,@(@{ node = 'Resumo'; type = 'main'; index = 0 })) }
  }
  settings = @{ executionOrder = 'v1' }
}

$c = Invoke-N8n POST '/workflows' $wf
try {
  Invoke-N8n POST "/workflows/$($c.id)/activate" | Out-Null; Start-Sleep 2
  $ok = 0
  foreach ($k in $casos) {
    $r = (Invoke-RestMethod -Uri "$N8N/webhook/tmp-busca?q=$([uri]::EscapeDataString($k[0]))&v=$($k[1])" -TimeoutSec 60).r
    $docs = @($r | ForEach-Object { $_.doc })
    $passou = ($docs -contains $k[2]) -and (-not $k[3] -or -not ($docs -contains $k[3]))
    if ($passou) { $ok++ }
    "`n[$(if ($passou) {'OK  '} else {'FALHOU'})] $($k[0])  (loja: $(if ($k[1]) {$k[1]} else {'nenhuma'}))"
    $r | ForEach-Object { "         {0:N3}  {1}" -f $_.sim, $_.doc }
  }
  "`n$ok de $($casos.Count) casos passaram."
} finally {
  Invoke-N8n POST "/workflows/$($c.id)/deactivate" | Out-Null; Start-Sleep 6
  try { Invoke-N8n DELETE "/workflows/$($c.id)" | Out-Null } catch { Start-Sleep 6; Invoke-N8n DELETE "/workflows/$($c.id)" | Out-Null }
}
