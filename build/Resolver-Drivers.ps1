# =====================================================================
# RhWinOS - roda no GitHub Actions. Guarda dentro da ISO uma copia de
# reserva dos enderecos oficiais de driver (caso o site do fabricante
# esteja fora do ar no 1o boot). O PC sempre tenta o mais novo primeiro.
# Nunca derruba o build: o que nao der para resolver fica vazio.
# =====================================================================
param([Parameter(Mandatory)][string]$Saida)

$ErrorActionPreference = 'Continue'
$UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
New-Item -ItemType Directory -Path $Saida -Force | Out-Null

function Get-Nv([int]$Psid, [int]$Pfid) {
    $u = "https://gfwsl.geforce.com/services_toolkit/services/com/nvidia/services/AjaxDriverService.php?func=DriverManualLookup&psid=$Psid&pfid=$Pfid&osID=57&languageCode=1033&isWHQL=1&dch=1&sort1=0&numberOfResults=1"
    try {
        $j = (Invoke-WebRequest -Uri $u -UserAgent $UA -TimeoutSec 60 -ErrorAction Stop).Content | ConvertFrom-Json
        return [uri]::UnescapeDataString("$($j.IDS[0].downloadInfo.DownloadURL)")
    } catch { return '' }
}

$nv = [ordered]@{
    atual = [ordered]@{ desktop = (Get-Nv 131 1066); notebook = (Get-Nv 133 1073) }
    r580  = [ordered]@{ desktop = (Get-Nv 101 817);  notebook = (Get-Nv 104 853) }
    r470  = [ordered]@{ desktop = (Get-Nv 95 703);   notebook = '' }
}
if ($nv.r470.desktop) { $nv.r470.notebook = $nv.r470.desktop -replace '-desktop-', '-notebook-' }

$amd = [ordered]@{ rdna = ''; legado = '' }
foreach ($p in @(
        'https://www.amd.com/en/support/downloads/drivers.html/graphics/radeon-rx/radeon-rx-9000-series/amd-radeon-rx-9070-xt.html',
        'https://www.amd.com/en/support/downloads/drivers.html/processors/ryzen/ryzen-5000-series/amd-ryzen-5-5500u.html')) {
    try {
        $t = (Invoke-WebRequest -Uri $p -UserAgent $UA -TimeoutSec 60 -ErrorAction Stop).Content
        foreach ($m in [regex]::Matches($t, 'https://drivers\.amd\.com/drivers/whql-amd-software-adrenalin-edition-[^"''<>\s]+?\.exe')) {
            if ($m.Value -match '(?i)vega|polaris') { if (-not $amd.legado) { $amd.legado = $m.Value } }
            elseif (-not $amd.rdna) { $amd.rdna = $m.Value }
        }
    } catch {}
}

$intelOk = $false
try {
    Invoke-WebRequest -Uri 'https://dsadata.intel.com/data/en' -UserAgent $UA -OutFile (Join-Path $Saida 'intel-dsa.zip') -TimeoutSec 120 -ErrorAction Stop
    $intelOk = $true
} catch { Write-Host "Aviso: catálogo Intel indisponível: $($_.Exception.Message)" }

$dados = [ordered]@{
    geradoEm = (Get-Date).ToUniversalTime().ToString('s') + 'Z'
    nvidia   = $nv
    amd      = $amd
    intelCatalogo = $intelOk
}
$json = $dados | ConvertTo-Json -Depth 5
[IO.File]::WriteAllText((Join-Path $Saida 'drivers.json'), $json, (New-Object System.Text.UTF8Encoding($false)))
Write-Host 'Endereços de driver guardados na ISO (reserva):'
Write-Host $json

# NVIDIA App (so entra em PC com placa NVIDIA): link oficial de reserva
$nvApp = ''
try {
    $t = (Invoke-WebRequest -Uri 'https://www.nvidia.com/en-us/software/nvidia-app/' -UserAgent $UA -TimeoutSec 60 -ErrorAction Stop).Content
    $m = [regex]::Match($t, 'https://us\.download\.nvidia\.com/nvapp/client/[\d.]+/x64/NVIDIA_app_v[\d.]+_x64\.exe')
    if ($m.Success) { $nvApp = $m.Value }
} catch { Write-Host "Aviso: página do NVIDIA App indisponível: $($_.Exception.Message)" }
$apps = [ordered]@{ geradoEm = $dados.geradoEm; NvidiaApp = $nvApp } | ConvertTo-Json
[IO.File]::WriteAllText((Join-Path $Saida 'apps.json'), $apps, (New-Object System.Text.UTF8Encoding($false)))
Write-Host "NVIDIA App (reserva): $nvApp"
