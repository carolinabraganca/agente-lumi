# Testa o subfluxo "Lumi | Passar para humano" sem passar pelo agente.
# Uso: powershell -File tests/testar-passar-humano.ps1 -Sessao <id> -Motivo <motivo> -Resumo "<texto>"
# Atenção: numa sessão que ainda não foi transferida, o subfluxo ENVIA o email de aviso.
param(
  [Parameter(Mandatory = $true)][string]$Sessao,
  [string]$Motivo = 'outro',
  [string]$Resumo = 'Teste do subfluxo de passagem para humano.'
)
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

$sub = (Invoke-N8n GET '/workflows?limit=200').data | Where-Object name -eq 'Lumi | Passar para humano' | Select-Object -First 1
if (-not $sub) { throw 'Subfluxo "Lumi | Passar para humano" não encontrado' }

$schema = @('session_id', 'motivo', 'resumo') | ForEach-Object { @{ id = $_; displayName = $_; required = $false; defaultMatch = $false; display = $true; canBeUsedToMatch = $true; type = 'string'; removed = $false } }
$wf = @{
  name = 'TMP - teste passar para humano (pode apagar)'
  nodes = @(
    @{ name = 'Webhook'; type = 'n8n-nodes-base.webhook'; typeVersion = 2; position = @(0,0); webhookId = 'tmp-humano'; parameters = @{ path = 'tmp-humano'; httpMethod = 'POST'; responseMode = 'lastNode'; options = @{} } },
    @{ name = 'Chamar subfluxo'; type = 'n8n-nodes-base.executeWorkflow'; typeVersion = 1.2; position = @(220,0); parameters = @{
        source = 'database'
        workflowId = @{ __rl = $true; value = $sub.id; mode = 'id' }
        workflowInputs = @{ mappingMode = 'defineBelow'; value = @{ session_id = '={{ $json.body.session_id }}'; motivo = '={{ $json.body.motivo }}'; resumo = '={{ $json.body.resumo }}' }; matchingColumns = @(); schema = $schema; attemptToConvertTypes = $false; convertFieldsToString = $true }
        options = @{ waitForSubWorkflow = $true } } }
  )
  connections = @{ 'Webhook' = @{ main = @(,@(@{ node = 'Chamar subfluxo'; type = 'main'; index = 0 })) } }
  settings = @{ executionOrder = 'v1' }
}

$c = Invoke-N8n POST '/workflows' $wf
try {
  Invoke-N8n POST "/workflows/$($c.id)/activate" | Out-Null; Start-Sleep 2
  $body = @{ session_id = $Sessao; motivo = $Motivo; resumo = $Resumo } | ConvertTo-Json
  Invoke-RestMethod -Method Post -Uri "$N8N/webhook/tmp-humano" -Body ([Text.Encoding]::UTF8.GetBytes($body)) -ContentType 'application/json; charset=utf-8' -TimeoutSec 60 | ConvertTo-Json -Depth 5
} finally {
  Invoke-N8n POST "/workflows/$($c.id)/deactivate" | Out-Null; Start-Sleep 6
  try { Invoke-N8n DELETE "/workflows/$($c.id)" | Out-Null } catch { Start-Sleep 6; Invoke-N8n DELETE "/workflows/$($c.id)" | Out-Null }
}
