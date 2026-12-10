# Testa o subfluxo "Lumi | Consultar pedido" sem passar pelo agente.
# Cria um fluxo temporário que chama o subfluxo, roda os casos e apaga o fluxo.
# Uso: powershell -File tests/testar-consulta-pedido.ps1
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

$sub = (Invoke-N8n GET '/workflows?limit=200').data | Where-Object name -eq 'Lumi | Consultar pedido' | Select-Object -First 1
if (-not $sub) { throw 'Subfluxo "Lumi | Consultar pedido" não encontrado' }
$t = Get-Date -Format 'yyyyMMddHHmmss'

# Nome do caso, número, email, sessão, campo a conferir, valor esperado
$casos = @(
  @('Pedido e email certos',                    'PL-10002',   'bruno.matos@example.com',  "teste-$t-a", 'success', 'True'),
  @('Digitação solta (minúscula, espaço)',      ' pl 10004 ', 'Diego.Alves@Example.com ', "teste-$t-b", 'success', 'True'),
  @('Atrasado traz orientação de humano',       'PL-10004',   'diego.alves@example.com',  "teste-$t-b", 'orientacao', 'Pedido atrasado: informe o status e passe o atendimento para a equipe humana.'),
  @('Extraviado traz orientação de humano',     'PL-10005',   'elisa.prado@example.com',  "teste-$t-c", 'orientacao', 'Pedido extraviado: informe o status e passe o atendimento para a equipe humana.'),
  @('Email de outra cliente: 1a falha',         'PL-10004',   'ana.ribeiro@example.com',  "teste-$t-d", 'tentativas_restantes', '1'),
  @('Pedido inexistente: 2a falha, transfere',  'PL-99999',   'diego.alves@example.com',  "teste-$t-d", 'transferir', 'True'),
  @('Formato inválido não conta como falha',    '10001',      'ana.ribeiro@example.com',  "teste-$t-e", 'transferir', 'False'),
  @('Resposta nunca traz email nem valor',      'PL-10001',   'ana.ribeiro@example.com',  "teste-$t-f", 'sem_dados_sensiveis', 'True')
)

$schema = @('numero_pedido', 'email', 'session_id') | ForEach-Object { @{ id = $_; displayName = $_; required = $false; defaultMatch = $false; display = $true; canBeUsedToMatch = $true; type = 'string'; removed = $false } }
$wf = @{
  name = 'TMP - teste consulta pedido (pode apagar)'
  nodes = @(
    @{ name = 'Webhook'; type = 'n8n-nodes-base.webhook'; typeVersion = 2; position = @(0,0); webhookId = 'tmp-pedido'; parameters = @{ path = 'tmp-pedido'; httpMethod = 'GET'; responseMode = 'lastNode'; options = @{} } },
    @{ name = 'Chamar subfluxo'; type = 'n8n-nodes-base.executeWorkflow'; typeVersion = 1.2; position = @(220,0); parameters = @{
        source = 'database'
        workflowId = @{ __rl = $true; value = $sub.id; mode = 'id' }
        workflowInputs = @{ mappingMode = 'defineBelow'; value = @{ numero_pedido = '={{ $json.query.numero }}'; email = '={{ $json.query.email }}'; session_id = '={{ $json.query.sessao }}' }; matchingColumns = @(); schema = $schema; attemptToConvertTypes = $false; convertFieldsToString = $true }
        options = @{ waitForSubWorkflow = $true } } }
  )
  connections = @{ 'Webhook' = @{ main = @(,@(@{ node = 'Chamar subfluxo'; type = 'main'; index = 0 })) } }
  settings = @{ executionOrder = 'v1' }
}

$c = Invoke-N8n POST '/workflows' $wf
try {
  Invoke-N8n POST "/workflows/$($c.id)/activate" | Out-Null; Start-Sleep 2
  $ok = 0
  foreach ($k in $casos) {
    $q = "numero=$([uri]::EscapeDataString($k[1]))&email=$([uri]::EscapeDataString($k[2]))&sessao=$($k[3])"
    $r = Invoke-RestMethod -Uri "$N8N/webhook/tmp-pedido?$q" -TimeoutSec 60
    $texto = $r | ConvertTo-Json -Depth 6 -Compress
    if ($k[4] -eq 'sem_dados_sensiveis') { $valor = [string](-not ($texto -match '@' -or $texto -match 'valor')) }
    else { $valor = [string]$r.($k[4]) }
    $passou = $valor -eq $k[5]
    if ($passou) { $ok++ }
    "[$(if ($passou) {'OK    '} else {'FALHOU'})] $($k[0])"
    "         $texto"
  }
  "`n$ok de $($casos.Count) casos passaram."
} finally {
  Invoke-N8n POST "/workflows/$($c.id)/deactivate" | Out-Null; Start-Sleep 6
  try { Invoke-N8n DELETE "/workflows/$($c.id)" | Out-Null } catch { Start-Sleep 6; Invoke-N8n DELETE "/workflows/$($c.id)" | Out-Null }
}
