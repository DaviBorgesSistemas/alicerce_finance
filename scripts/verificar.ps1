<#
.SYNOPSIS
  Roda as verificações do Alicerce e imprime uma linha por etapa.

.DESCRIPTION
  Usa o Flutter indicado em ALICERCE_FLUTTER (padrão: C:\fvm\versions\3.47.5), para não depender
  do SDK que estiver no PATH do terminal. Só mostra o log de uma etapa quando ela falha.

.EXAMPLE
  scripts\verificar.ps1                      # gerar, formato, análise e testes
  scripts\verificar.ps1 -Etapa analise       # só a análise
  scripts\verificar.ps1 -Etapa testes -Pacote alicerce_core
#>
param(
  [ValidateSet('tudo', 'gerar', 'formato', 'analise', 'testes')]
  [string] $Etapa = 'tudo',

  [ValidateSet('todos', 'alicerce_core', 'alicerce_data', 'alicerce_app')]
  [string] $Pacote = 'todos',

  # Linhas de log mostradas quando uma etapa falha.
  [int] $LinhasDeErro = 40
)

$ErrorActionPreference = 'Continue'
$raiz = Split-Path -Parent $PSScriptRoot
$flutterDir = if ($env:ALICERCE_FLUTTER) { $env:ALICERCE_FLUTTER } else { 'C:\fvm\versions\3.47.5' }

if (-not (Test-Path "$flutterDir\bin\flutter.bat")) {
  Write-Host "Flutter nao encontrado em $flutterDir. Defina ALICERCE_FLUTTER ou rode: fvm install 3.47.5"
  exit 2
}
$env:PATH = "$flutterDir\bin;$flutterDir\bin\cache\dart-sdk\bin;$env:PATH"

$falhas = 0

function Invoke-Etapa {
  param([string] $Nome, [string] $Pasta, [scriptblock] $Comando)

  $relogio = [Diagnostics.Stopwatch]::StartNew()
  Push-Location (Join-Path $raiz $Pasta)
  $saida = & $Comando 2>&1 | ForEach-Object { "$_" }
  $codigo = $LASTEXITCODE
  Pop-Location
  $segundos = [int] $relogio.Elapsed.TotalSeconds

  if ($codigo -eq 0) {
    Write-Host ("OK      {0} ({1}s)" -f $Nome, $segundos)
    return
  }
  $script:falhas++
  Write-Host ("FALHOU  {0} ({1}s)" -f $Nome, $segundos)
  $saida | Select-Object -Last $LinhasDeErro | ForEach-Object { Write-Host "        $_" }
}

function Test-Selecionado([string] $etapaDoPasso, [string] $pacoteDoPasso) {
  $etapaCombina = $Etapa -eq 'tudo' -or $Etapa -eq $etapaDoPasso
  $pacoteCombina = $Pacote -eq 'todos' -or $Pacote -eq $pacoteDoPasso
  return $etapaCombina -and $pacoteCombina
}

if ($Etapa -in 'tudo', 'gerar') {
  Invoke-Etapa 'pub get' '.' { flutter pub get }
}

# O código do drift (*.g.dart) não vai para o git; mudou schema ou tabela? Gere de novo.
if (Test-Selecionado 'gerar' 'alicerce_data') {
  Invoke-Etapa 'build_runner (drift)' 'packages\alicerce_data' { dart run build_runner build --delete-conflicting-outputs }
}

if ($Etapa -in 'tudo', 'formato') {
  # --set-exit-if-changed: arquivo fora do padrão reprova em vez de ser reescrito em silêncio.
  Invoke-Etapa 'dart format' '.' { dart format . --output=none --set-exit-if-changed }
}

if (Test-Selecionado 'analise' 'alicerce_core') { Invoke-Etapa 'analise alicerce_core' 'packages\alicerce_core' { dart analyze } }
if (Test-Selecionado 'analise' 'alicerce_data') { Invoke-Etapa 'analise alicerce_data' 'packages\alicerce_data' { dart analyze } }
if (Test-Selecionado 'analise' 'alicerce_app') { Invoke-Etapa 'analise alicerce_app' 'apps\alicerce_app' { flutter analyze } }

if (Test-Selecionado 'testes' 'alicerce_core') { Invoke-Etapa 'testes alicerce_core' 'packages\alicerce_core' { dart test --reporter failures-only } }
if (Test-Selecionado 'testes' 'alicerce_data') { Invoke-Etapa 'testes alicerce_data' 'packages\alicerce_data' { dart test --reporter failures-only } }
if (Test-Selecionado 'testes' 'alicerce_app') { Invoke-Etapa 'testes alicerce_app' 'apps\alicerce_app' { flutter test --reporter failures-only } }

if ($falhas -gt 0) {
  Write-Host "`n$falhas etapa(s) falharam."
  exit 1
}
Write-Host "`nTudo certo."
