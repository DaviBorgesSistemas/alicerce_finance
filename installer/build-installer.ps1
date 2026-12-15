<#
.SYNOPSIS
Gera o instalador do Alicerce (installer\dist\Alicerce-Setup.exe) com um comando.

.DESCRIPTION
1. Build de release do app com o Flutter do projeto (.fvmrc), se existir.
2. Copia as DLLs do Visual C++ para a pasta Release (sem elas o app não abre
   num Windows limpo).
3. Compila installer\alicerce.iss com o Inno Setup, passando a versão lida do
   pubspec.yaml do app (a única fonte da versão).

.EXAMPLE
.\installer\build-installer.ps1
#>

$ErrorActionPreference = 'Stop'

$repositoryRoot = Split-Path -Parent $PSScriptRoot
$appDirectory = Join-Path $repositoryRoot 'apps\alicerce_app'
$releaseDirectory = Join-Path $appDirectory 'build\windows\x64\runner\Release'
$visualCppDlls = @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')

function Get-AppVersion {
    $pubspec = Get-Content (Join-Path $appDirectory 'pubspec.yaml') -Raw
    # "1.0.0+3": o instalador usa só a parte X.Y.Z; o "+3" é o número de build do Flutter.
    $match = [regex]::Match($pubspec, '(?m)^version:\s*(\d+\.\d+\.\d+)')
    if (-not $match.Success) { throw 'Não achei a linha "version: X.Y.Z" no pubspec.yaml do app.' }
    return $match.Groups[1].Value
}

function Get-FlutterCommand {
    $fvmrcPath = Join-Path $repositoryRoot '.fvmrc'
    if (Test-Path $fvmrcPath) {
        $pinnedVersion = (Get-Content $fvmrcPath -Raw | ConvertFrom-Json).flutter
        $fvmFlutter = Join-Path $repositoryRoot ".fvm\versions\$pinnedVersion\bin\flutter.bat"
        if (Test-Path $fvmFlutter) { return $fvmFlutter }
        Write-Warning "Flutter $pinnedVersion do projeto (.fvmrc) não está em .fvm\versions; usando o flutter do PATH."
    }
    $pathFlutter = Get-Command flutter -ErrorAction SilentlyContinue
    if (-not $pathFlutter) { throw 'Flutter não encontrado: instale-o ou rode "fvm install" na raiz do projeto.' }
    return $pathFlutter.Source
}

function Get-InnoSetupCompiler {
    $onPath = Get-Command iscc -ErrorAction SilentlyContinue
    if ($onPath) { return $onPath.Source }
    $knownLocations = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
        (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
    )
    $found = $knownLocations | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $found) {
        throw 'Inno Setup 6 não encontrado. Instale com "winget install JRSoftware.InnoSetup" ou em https://jrsoftware.org/isinfo.php.'
    }
    return $found
}

function Invoke-Checked([string] $description, [scriptblock] $command) {
    Write-Host "==> $description" -ForegroundColor Cyan
    & $command
    if ($LASTEXITCODE -ne 0) { throw "Falhou: $description (código $LASTEXITCODE)." }
}

$appVersion = Get-AppVersion
$flutter = Get-FlutterCommand
$innoSetupCompiler = Get-InnoSetupCompiler
Write-Host "Alicerce $appVersion | Flutter: $flutter"

Push-Location $appDirectory
try {
    Invoke-Checked 'Build de release do app' { & $flutter build windows --release }
}
finally {
    Pop-Location
}

Write-Host '==> Copiando as DLLs do Visual C++' -ForegroundColor Cyan
foreach ($dll in $visualCppDlls) {
    Copy-Item (Join-Path $env:SystemRoot "System32\$dll") $releaseDirectory -Force
}

$innoScript = Join-Path $PSScriptRoot 'alicerce.iss'
Invoke-Checked 'Compilando o instalador' { & $innoSetupCompiler "/DAppVersion=$appVersion" $innoScript }

$installer = Join-Path $PSScriptRoot 'dist\Alicerce-Setup.exe'
Write-Host "Pronto: $installer" -ForegroundColor Green
