# =====================================================================
# RhWinOS Generico - monta a ISO no GitHub Actions (windows-latest)
#   1. baixa a ISO base (Google Drive com gdown; confere o tamanho)
#   2. extrai e apaga a ISO base
#   3. deixa so as edicoes Home, Home Single Language e Pro
#   4. em cada edicao: scripts do RhWinOS, servicos, registro, apps
#   5. boot.wim: libera PCs sem TPM / Secure Boot / CPU / RAM
#   6. autounattend.xml, gera a ISO (oscdimg), SHA256
#   7. divide em partes de 1,9 GB + JUNTAR.bat + LEIA-ME.txt
# =====================================================================
[CmdletBinding()]
param(
    [ValidateSet('drive', 'avaliacao')][string]$Fonte = 'drive',
    [Parameter(Mandatory)][string]$Trabalho,
    [string]$DriveId = '1rbB0CTn8sGgG9jLhcLhYypMCNfUiJRqQ',
    [long]$TamanhoEsperado = 8731574272,
    [string]$Data = (Get-Date -Format 'yyyyMMdd')
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Repo = Split-Path -Parent $PSScriptRoot
$Cfg = Import-PowerShellDataFile -Path (Join-Path $Repo 'sistema\Config.psd1')

$IsoDir   = Join-Path $Trabalho 'iso'
$Mnt      = Join-Path $Trabalho 'mnt'
$Carga    = Join-Path $Trabalho 'carga\RhWinOS'
$Saida    = Join-Path $Trabalho 'saida'
$Logs     = Join-Path $Trabalho 'logs'
$IsoBase  = Join-Path $Trabalho 'base.iso'
$Trab     = Join-Path $Trabalho 'trabalho.wim'
$NomeIso  = "RhWinOS-Generico_$Data.iso"
$IsoFinal = Join-Path $Trabalho $NomeIso
$TamParte = 1900MB    # 1,9 GB por parte (limite do Release: 2 GB)

$Temp     = Join-Path $Trabalho 'temp'
foreach ($d in @($Trabalho, $Logs, $Saida, $Temp)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
# DISM e o gdown usam a pasta temporaria: fica no disco de trabalho (o C: do runner tem pouco espaco)
$env:TEMP = $Temp; $env:TMP = $Temp
Start-Transcript -Path (Join-Path $Logs 'build.log') -Force | Out-Null

$script:Relogio = [Diagnostics.Stopwatch]::StartNew()
function Etapa([string]$Nome) {
    Write-Host ("::endgroup::")
    Write-Host ("::group::[{0:hh\:mm\:ss}] {1}" -f $script:Relogio.Elapsed, $Nome)
}

function Erro([string]$Msg) {
    Write-Host "::error::$Msg"
    throw $Msg
}

function Nativo {
    # roda um programa e para o build se o codigo de saida nao for aceito
    param([string]$Exe, [string[]]$Argumentos, [int[]]$Aceitos = @(0))
    $ErrorActionPreference = 'Continue'
    Write-Host ">> $Exe $($Argumentos -join ' ')"
    & $Exe @Argumentos 2>&1 | Out-Host
    $c = $LASTEXITCODE
    if ($Aceitos -notcontains $c) { Erro "$Exe terminou com código $c" }
}

function Reg([string[]]$A) {
    $ErrorActionPreference = 'Continue'
    $null = & reg.exe @A 2>&1
    return $LASTEXITCODE
}

function Espaco {
    Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Used -or $_.Free } | ForEach-Object {
        Write-Host ("  {0}: livre {1:N1} GB" -f $_.Name, ($_.Free / 1GB))
    }
}

function Get-InfoWim([string]$Arquivo) {
    $ErrorActionPreference = 'Continue'
    $txt = (& dism.exe /English /Get-WimInfo "/WimFile:$Arquivo" 2>&1) -join "`n"
    $lista = @()
    foreach ($m in [regex]::Matches($txt, 'Index : (\d+)\s*\r?\nName : ([^\r\n]+)')) {
        $i = [int]$m.Groups[1].Value
        $det = (& dism.exe /English /Get-WimInfo "/WimFile:$Arquivo" "/Index:$i" 2>&1) -join "`n"
        $ed = ''
        if ($det -match '(?m)^Edition : ([^\r\n]+)') { $ed = $Matches[1].Trim() }
        $lista += [pscustomobject]@{ Indice = $i; Nome = $m.Groups[2].Value.Trim(); Edicao = $ed }
    }
    return ,$lista
}

Write-Host "::group::Início"
Write-Host "RhWinOS Genérico $Data | fonte=$Fonte | trabalho=$Trabalho"
Espaco
try { Add-MpPreference -ExclusionPath $Trabalho -ErrorAction Stop } catch {}
try { Set-MpPreference -DisableRealtimeMonitoring $true -ErrorAction Stop } catch {}

# ---------------------------------------------------------------------
Etapa 'Ferramentas: oscdimg (Windows ADK) e 7-Zip'
function Find-Oscdimg {
    $c = @(
        "${env:ProgramFiles(x86)}\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe",
        "$env:ProgramFiles\Windows Kits\10\Assessment and Deployment Kit\Deployment Tools\amd64\Oscdimg\oscdimg.exe"
    ) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($c) { return $c }
    $r = Get-ChildItem "${env:ProgramFiles(x86)}\Windows Kits" -Recurse -Filter oscdimg.exe -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -match '\\amd64\\' } | Select-Object -First 1
    if ($r) { return $r.FullName }
    return $null
}
$Oscdimg = Find-Oscdimg
if (-not $Oscdimg) {
    foreach ($link in @('https://go.microsoft.com/fwlink/?linkid=2289980', 'https://go.microsoft.com/fwlink/?linkid=2337875')) {
        try {
            $adk = Join-Path $Trabalho 'adksetup.exe'
            & curl.exe -L --fail --retry 5 -s -o $adk $link
            if ($LASTEXITCODE -ne 0) { continue }
            Write-Host "Instalando Windows ADK (Deployment Tools) de $link ..."
            $p = Start-Process -FilePath $adk -ArgumentList '/quiet', '/norestart', '/ceip', 'off', '/features', 'OptionId.DeploymentTools' -Wait -PassThru
            Write-Host "adksetup: código $($p.ExitCode)"
        } catch { Write-Host "ADK: $($_.Exception.Message)" }
        $Oscdimg = Find-Oscdimg
        if ($Oscdimg) { break }
    }
}
if (-not $Oscdimg) {
    Write-Host 'Tentando Chocolatey (windows-adk-deploy)...'
    & choco install windows-adk-deploy -y --no-progress 2>&1 | Out-Host
    $Oscdimg = Find-Oscdimg
}
if (-not $Oscdimg) { Erro 'Não consegui o oscdimg.exe (Windows ADK).' }
Write-Host "oscdimg: $Oscdimg"

$SeteZip = "$env:ProgramFiles\7-Zip"
if (-not (Test-Path "$SeteZip\7z.exe")) {
    & choco install 7zip -y --no-progress 2>&1 | Out-Host
}
if (-not (Test-Path "$SeteZip\7z.exe")) { Erro '7-Zip não encontrado no runner.' }

# ---------------------------------------------------------------------
Etapa 'Baixar a ISO base'
if (Test-Path $IsoBase) { Remove-Item $IsoBase -Force }
if ($Fonte -eq 'drive') {
    $msgLink = "Não consegui baixar a ISO base do Google Drive (ID $DriveId). " +
               "O link PRECISA estar como 'Qualquer pessoa com o link' (Leitor): abra o arquivo no Google Drive > Compartilhar > Acesso geral > 'Qualquer pessoa com o link' e rode o workflow de novo."
    & python -m pip install --quiet --upgrade gdown 2>&1 | Out-Host
    $ok = $false
    for ($t = 1; $t -le 3 -and -not $ok; $t++) {
        Write-Host "gdown: tentativa $t"
        $ErrorActionPreference = 'Continue'
        if ($t -eq 1) { & python -m gdown -q "https://drive.google.com/uc?id=$DriveId" -O $IsoBase 2>&1 | Out-Host }
        else { & python -m gdown -q --continue "https://drive.google.com/uc?id=$DriveId" -O $IsoBase 2>&1 | Out-Host }
        $codigo = $LASTEXITCODE
        $ErrorActionPreference = 'Stop'
        if ($codigo -eq 0 -and (Test-Path $IsoBase) -and (Get-Item $IsoBase).Length -eq $TamanhoEsperado) { $ok = $true; break }
        if ((Test-Path $IsoBase) -and (Get-Item $IsoBase).Length -lt 10MB) { Remove-Item $IsoBase -Force }
        Start-Sleep -Seconds 20
    }
    if (-not (Test-Path $IsoBase)) { Erro $msgLink }
    $tam = (Get-Item $IsoBase).Length
    if ($tam -ne $TamanhoEsperado) {
        Erro ("A ISO base veio com {0:N0} bytes, mas o esperado é {1:N0} (Win11_pt-BR_x64.iso). {2}" -f $tam, $TamanhoEsperado, $msgLink)
    }
    Write-Host ("ISO base OK: {0:N0} bytes" -f $tam)
} else {
    # validacao do processo com a ISO oficial de avaliacao (Enterprise, pt-BR) da Microsoft
    $url = 'https://go.microsoft.com/fwlink/?LinkId=2382605&clcid=0x416&culture=pt-br&country=br'
    Nativo 'curl.exe' @('-L', '--fail', '--retry', '5', '--retry-delay', '10', '-s', '-S', '-o', $IsoBase, $url)
    $tam = (Get-Item $IsoBase).Length
    if ($tam -lt 3GB) { Erro "ISO de avaliação com tamanho estranho: $tam bytes" }
    Write-Host ("ISO de avaliação: {0:N0} bytes" -f $tam)
}

# ---------------------------------------------------------------------
Etapa 'Extrair a ISO base (e apagar a ISO base)'
if (Test-Path $IsoDir) { Remove-Item $IsoDir -Recurse -Force }
New-Item -ItemType Directory -Path $IsoDir -Force | Out-Null
$img = Mount-DiskImage -ImagePath $IsoBase -PassThru
$letra = $null
for ($t = 0; $t -lt 20 -and -not $letra; $t++) {
    $letra = ($img | Get-Volume -ErrorAction SilentlyContinue).DriveLetter
    if (-not $letra) { Start-Sleep -Seconds 2 }
}
if (-not $letra) { Erro 'Não consegui montar a ISO base.' }
Nativo 'robocopy.exe' @("$($letra):\", $IsoDir, '/E', '/R:2', '/W:2', '/NFL', '/NDL', '/NJH', '/NP') -Aceitos @(0, 1, 2, 3, 4, 5, 6, 7)
Dismount-DiskImage -ImagePath $IsoBase | Out-Null
Remove-Item $IsoBase -Force
Nativo 'attrib.exe' @('-R', "$IsoDir\*", '/S', '/D')
Espaco

# ---------------------------------------------------------------------
Etapa 'Escolher edições (Home, Home Single Language, Pro)'
$src = Join-Path $IsoDir 'sources'
$origem = @('install.wim', 'install.esd') | ForEach-Object { Join-Path $src $_ } | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $origem) { Erro 'install.wim / install.esd não encontrado na ISO base.' }
$info = Get-InfoWim $origem
$info | Format-Table -AutoSize | Out-Host
$desejadas = @('Core', 'CoreSingleLanguage', 'Professional')
$escolhidas = @()
foreach ($e in $desejadas) { $escolhidas += @($info | Where-Object { $_.Edicao -eq $e }) }
if ($escolhidas.Count -eq 0) {
    Write-Host '::warning::Nenhuma edição Home/Pro encontrada: mantendo todas (ISO de validação?).'
    $escolhidas = $info
}
Write-Host ("Edições mantidas: {0}" -f (($escolhidas | ForEach-Object { "$($_.Nome) [$($_.Edicao)]" }) -join ', '))
if (Test-Path $Trab) { Remove-Item $Trab -Force }
foreach ($e in $escolhidas) {
    Nativo 'dism.exe' @('/English', '/Export-Image', "/SourceImageFile:$origem", "/SourceIndex:$($e.Indice)", "/DestinationImageFile:$Trab", '/Compress:max', '/CheckIntegrity')
}
Remove-Item $origem -Force
$edicoes = Get-InfoWim $Trab
Espaco

# ---------------------------------------------------------------------
Etapa 'Preparar arquivos do RhWinOS (C:\RhWinOS)'
if (Test-Path (Split-Path -Parent $Carga)) { Remove-Item (Split-Path -Parent $Carga) -Recurse -Force }
New-Item -ItemType Directory -Path $Carga -Force | Out-Null
Copy-Item -Path (Join-Path $Repo 'sistema\*') -Destination $Carga -Recurse -Force
New-Item -ItemType Directory -Path "$Carga\bin", "$Carga\dados", "$Carga\logs" -Force | Out-Null
Copy-Item "$SeteZip\7z.exe", "$SeteZip\7z.dll" -Destination "$Carga\bin" -Force
if (Test-Path "$SeteZip\License.txt") { Copy-Item "$SeteZip\License.txt" "$Carga\bin\7-Zip-Licenca.txt" -Force }
& (Join-Path $PSScriptRoot 'Resolver-Drivers.ps1') -Saida "$Carga\dados"
Get-ChildItem $Carga -Recurse | Select-Object FullName, Length | Format-Table -AutoSize | Out-Host

# ---------------------------------------------------------------------
function Set-RegistroOffline([string]$Cs) {
    # servicos
    foreach ($s in $Cfg.ServicosDesativar) {
        $k = "HKLM\RH_SYS\$Cs\Services\$($s.Nome)"
        if ((Reg @('query', $k, '/v', 'Start')) -eq 0) {
            $null = Reg @('add', $k, '/v', 'Start', '/t', 'REG_DWORD', '/d', '4', '/f')
            Write-Host "  serviço desativado: $($s.Nome)"
        } else { Write-Host "  (não existe nesta edição: $($s.Nome))" }
    }
    foreach ($s in $Cfg.ServicosManual) {
        $k = "HKLM\RH_SYS\$Cs\Services\$($s.Nome)"
        if ((Reg @('query', $k, '/v', 'Start')) -eq 0) {
            $null = Reg @('add', $k, '/v', 'Start', '/t', 'REG_DWORD', '/d', '3', '/f')
            Write-Host "  serviço em manual: $($s.Nome)"
        }
    }
    # ajustes de registro
    foreach ($i in $Cfg.Registro) {
        $c = $i.Chave
        if ($i.Raiz -eq 'HKCU') { $k = "HKLM\RH_USER\$c" }
        elseif ($c -like 'SOFTWARE\*') { $k = 'HKLM\RH_SOFT\' + $c.Substring(9) }
        elseif ($c -like 'SYSTEM\CurrentControlSet\*') { $k = "HKLM\RH_SYS\$Cs\" + $c.Substring(25) }
        elseif ($c -like 'SYSTEM\*') { $k = 'HKLM\RH_SYS\' + $c.Substring(7) }
        else { Write-Host "  chave ignorada: $c"; continue }
        switch ($i.Tipo) {
            'DWord'   { $r = Reg @('add', $k, '/v', $i.Nome, '/t', 'REG_DWORD', '/d', ([string]$i.Valor), '/f') }
            'String'  { $r = Reg @('add', $k, '/v', $i.Nome, '/t', 'REG_SZ', '/d', ([string]$i.Valor), '/f') }
            'Binary'  { $r = Reg @('add', $k, '/v', $i.Nome, '/t', 'REG_BINARY', '/d', ([string]$i.Valor), '/f') }
            'Remover' { $null = Reg @('delete', $k, '/v', $i.Nome, '/f'); $r = 0 }
        }
        if ($r -ne 0) { Write-Host "::warning::Falha ao gravar $k\$($i.Nome)" }
    }
    $null = Reg @('add', 'HKLM\RH_SOFT\RhWinOS', '/v', 'Versao', '/t', 'REG_SZ', '/d', "RhWinOS Generico $Data", '/f')
}

function Mount-Colmeias {
    $hv = @(
        @{ N = 'RH_SOFT'; A = "$Mnt\Windows\System32\config\SOFTWARE" }
        @{ N = 'RH_SYS';  A = "$Mnt\Windows\System32\config\SYSTEM" }
        @{ N = 'RH_USER'; A = "$Mnt\Users\Default\NTUSER.DAT" }
    )
    foreach ($h in $hv) {
        if ((Reg @('load', "HKLM\$($h.N)", $h.A)) -ne 0) { Erro "reg load falhou: $($h.A)" }
    }
}

function Dismount-Colmeias([string[]]$Nomes = @('RH_SOFT', 'RH_SYS', 'RH_USER')) {
    foreach ($n in $Nomes) {
        $ok = $false
        for ($t = 0; $t -lt 15 -and -not $ok; $t++) {
            [GC]::Collect(); [GC]::WaitForPendingFinalizers()
            if ((Reg @('unload', "HKLM\$n")) -eq 0) { $ok = $true } else { Start-Sleep -Seconds 2 }
        }
        if (-not $ok) { Write-Host "::warning::reg unload $n falhou" }
    }
}

function Enable-NetFx3Offline {
    # .NET 3.5 (jogos antigos) ligado direto na imagem, com os arquivos da propria ISO
    $sxs = Join-Path $src 'sxs'
    if (-not (Test-Path $sxs)) { Write-Host '::warning::sources\sxs não existe: o .NET 3.5 será ligado no 1º boot.'; return }
    $ErrorActionPreference = 'Continue'
    & dism.exe /English "/Image:$Mnt" /Enable-Feature /FeatureName:NetFx3 /All /LimitAccess "/Source:$sxs" 2>&1 | Select-Object -Last 3 | Out-Host
    $c = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($c -eq 0 -or $c -eq 3010) { Write-Host '  .NET 3.5 ligado na imagem' } else { Write-Host "::warning::.NET 3.5 offline falhou (código $c); o 1º boot liga." }
}

function Remove-RecallOffline {
    # Recall (kit AllyOS / Optimize): recurso removido da imagem, se esta versao do Windows tiver
    $ErrorActionPreference = 'Continue'
    $info = (& dism.exe /English "/Image:$Mnt" /Get-FeatureInfo /FeatureName:Recall 2>&1) -join "`n"
    if ($LASTEXITCODE -ne 0 -or $info -notmatch '(?m)^State : (\S+)') { $ErrorActionPreference = 'Stop'; Write-Host '  Recall: não existe nesta imagem'; return }
    if ($Matches[1] -eq 'DisabledWithPayloadRemoved') { $ErrorActionPreference = 'Stop'; Write-Host '  Recall: já removido'; return }
    $null = & dism.exe /English "/Image:$Mnt" /Disable-Feature /FeatureName:Recall /Remove 2>&1
    $c = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($c -eq 0 -or $c -eq 3010) { Write-Host '  Recall removido da imagem' } else { Write-Host "::warning::Recall offline falhou (código $c); o 1º boot remove." }
}

function Remove-CapacidadesOffline {
    $ErrorActionPreference = 'Continue'
    $txt = (& dism.exe /English "/Image:$Mnt" /Get-Capabilities 2>&1) -join "`n"
    $caps = @([regex]::Matches($txt, '(?m)^Capability Identity : (\S+)\s*\r?\nState : Installed') | ForEach-Object { $_.Groups[1].Value })
    foreach ($cap in $caps) {
        foreach ($pad in $Cfg.CapacidadesRemover) {
            if ($cap.StartsWith("$pad~", [StringComparison]::OrdinalIgnoreCase)) {
                $null = & dism.exe /English "/Image:$Mnt" /Remove-Capability "/CapabilityName:$cap" 2>&1
                Write-Host ("  recurso removido: {0} (código {1})" -f $cap, $LASTEXITCODE)
                break
            }
        }
    }
    $ErrorActionPreference = 'Stop'
}

function Remove-AppsOffline {
    $ErrorActionPreference = 'Continue'
    $txt = (& dism.exe /English "/Image:$Mnt" /Get-ProvisionedAppxPackages 2>&1) -join "`n"
    $pacotes = @([regex]::Matches($txt, '(?m)^PackageName : (\S+)') | ForEach-Object { $_.Groups[1].Value })
    foreach ($p in $pacotes) {
        foreach ($pad in $Cfg.AppsRemover) {
            if ($p.StartsWith("$($pad)_", [StringComparison]::OrdinalIgnoreCase)) {
                $null = & dism.exe /English "/Image:$Mnt" /Remove-ProvisionedAppxPackage "/PackageName:$p" 2>&1
                Write-Host ("  app removido: {0} (código {1})" -f $p, $LASTEXITCODE)
                break
            }
        }
    }
}

foreach ($ed in $edicoes) {
    Etapa ("Ajustar edição {0}: {1} [{2}]" -f $ed.Indice, $ed.Nome, $ed.Edicao)
    if (Test-Path $Mnt) { Remove-Item $Mnt -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Path $Mnt -Force | Out-Null
    Nativo 'dism.exe' @('/English', '/Mount-Image', "/ImageFile:$Trab", "/Index:$($ed.Indice)", "/MountDir:$Mnt")
    $colmeias = $false
    try {
        Nativo 'robocopy.exe' @($Carga, "$Mnt\RhWinOS", '/E', '/R:1', '/W:1', '/NFL', '/NDL', '/NJH', '/NJS', '/NP') -Aceitos @(0, 1, 2, 3)
        $desk = "$Mnt\Users\Public\Desktop"
        New-Item -ItemType Directory -Path $desk -Force | Out-Null
        Copy-Item "$Carga\Verificar.ps1" "$desk\Verificar.ps1" -Force
        Remove-AppsOffline
        Remove-CapacidadesOffline
        Remove-RecallOffline
        Enable-NetFx3Offline
        Mount-Colmeias; $colmeias = $true
        $sel = (& reg.exe query 'HKLM\RH_SYS\Select' /v Current 2>&1) -join ' '
        $n = 1
        if ($sel -match 'Current\s+REG_DWORD\s+0x([0-9a-fA-F]+)') { $n = [Convert]::ToInt32($Matches[1], 16) }
        $cs = 'ControlSet{0:D3}' -f $n
        Write-Host "  conjunto de controle: $cs"
        Set-RegistroOffline $cs
        $null = Reg @('add', 'HKLM\RH_SOFT\RhWinOS', '/v', 'Edicao', '/t', 'REG_SZ', '/d', "$($ed.Edicao)", '/f')
        Dismount-Colmeias; $colmeias = $false
    } catch {
        if ($colmeias) { Dismount-Colmeias }
        $ErrorActionPreference = 'Continue'
        & dism.exe /English /Unmount-Image "/MountDir:$Mnt" /Discard 2>&1 | Out-Host
        throw
    }
    Nativo 'dism.exe' @('/English', '/Unmount-Image', "/MountDir:$Mnt", '/Commit')
    Espaco
}

# ---------------------------------------------------------------------
Etapa 'boot.wim: liberar PCs que o Windows 11 recusa'
$boot = Join-Path $src 'boot.wim'
$bootInfo = Get-InfoWim $boot
$idxSetup = ($bootInfo | Where-Object { $_.Nome -match 'Setup' } | Select-Object -First 1).Indice
if (-not $idxSetup) { $idxSetup = ($bootInfo | Select-Object -Last 1).Indice }
if (Test-Path $Mnt) { Remove-Item $Mnt -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Path $Mnt -Force | Out-Null
Nativo 'dism.exe' @('/English', '/Mount-Image', "/ImageFile:$boot", "/Index:$idxSetup", "/MountDir:$Mnt")
try {
    if ((Reg @('load', 'HKLM\RH_PE', "$Mnt\Windows\System32\config\SYSTEM")) -ne 0) { Erro 'reg load do boot.wim falhou' }
    foreach ($v in @('BypassTPMCheck', 'BypassSecureBootCheck', 'BypassRAMCheck', 'BypassCPUCheck', 'BypassStorageCheck', 'BypassDiskCheck')) {
        $null = Reg @('add', 'HKLM\RH_PE\Setup\LabConfig', '/v', $v, '/t', 'REG_DWORD', '/d', '1', '/f')
    }
    $null = Reg @('add', 'HKLM\RH_PE\Setup\MoSetup', '/v', 'AllowUpgradesWithUnsupportedTPMOrCPU', '/t', 'REG_DWORD', '/d', '1', '/f')
    Dismount-Colmeias @('RH_PE')
} catch {
    Dismount-Colmeias @('RH_PE')
    $ErrorActionPreference = 'Continue'
    & dism.exe /English /Unmount-Image "/MountDir:$Mnt" /Discard 2>&1 | Out-Host
    throw
}
Nativo 'dism.exe' @('/English', '/Unmount-Image', "/MountDir:$Mnt", '/Commit')
Remove-Item $Mnt -Recurse -Force -ErrorAction SilentlyContinue

# ---------------------------------------------------------------------
Etapa 'Imagem final (install.esd compactado)'
$esd = Join-Path $src 'install.esd'
$wimFinal = Join-Path $src 'install.wim'
$okEsd = $true
foreach ($ed in $edicoes) {
    $ErrorActionPreference = 'Continue'
    & dism.exe /English /Export-Image "/SourceImageFile:$Trab" "/SourceIndex:$($ed.Indice)" "/DestinationImageFile:$esd" /Compress:recovery 2>&1 | Out-Host
    $c = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if ($c -ne 0) { $okEsd = $false; break }
}
if (-not $okEsd) {
    Write-Host '::warning::Exportação para ESD falhou; usando install.wim com compressão máxima.'
    if (Test-Path $esd) { Remove-Item $esd -Force }
    foreach ($ed in $edicoes) {
        Nativo 'dism.exe' @('/English', '/Export-Image', "/SourceImageFile:$Trab", "/SourceIndex:$($ed.Indice)", "/DestinationImageFile:$wimFinal", '/Compress:max')
    }
}
Remove-Item $Trab -Force
Get-InfoWim (@($esd, $wimFinal) | Where-Object { Test-Path $_ } | Select-Object -First 1) | Format-Table -AutoSize | Out-Host
Get-ChildItem $src -Filter 'install.*' | Select-Object Name, @{ n = 'GB'; e = { [math]::Round($_.Length / 1GB, 2) } } | Format-Table | Out-Host

# ---------------------------------------------------------------------
Etapa 'autounattend.xml e ISO (oscdimg)'
Copy-Item (Join-Path $Repo 'iso\autounattend.xml') (Join-Path $IsoDir 'autounattend.xml') -Force
# pasta para o backup "Exportar minhas configuracoes": o 1o boot restaura sozinho o .zip que estiver aqui
$mc = Join-Path $IsoDir 'MinhasConfiguracoes'
New-Item -ItemType Directory -Path $mc -Force | Out-Null
Set-Content -Path (Join-Path $mc 'LEIA-ME.txt') -Encoding UTF8 -Value @(
    'RhWinOS - MinhasConfiguracoes'
    ''
    'Coloque aqui (nesta pasta do pendrive) o .zip criado pelo atalho'
    '"Exportar minhas configurações" (RhWinOS-MinhasConfiguracoes_*.zip ou AllyOS-MinhasConfiguracoes*.zip).'
    'No 1º boot o RhWinOS restaura sozinho: Wi-Fi, Lossless Scaling, seus apps (winget),'
    'placa de vídeo por jogo, tema e papel de parede.'
    ''
    'O .zip tem as senhas do Wi-Fi: ele fica só no seu pendrive, nunca vai para a ISO publicada.'
)
$etfs = Join-Path $IsoDir 'boot\etfsboot.com'
$efi = Join-Path $IsoDir 'efi\microsoft\boot\efisys.bin'
if (-not (Test-Path $etfs) -or -not (Test-Path $efi)) { Erro 'Arquivos de boot (etfsboot.com / efisys.bin) não encontrados.' }
if (Test-Path $IsoFinal) { Remove-Item $IsoFinal -Force }
Nativo $Oscdimg @('-m', '-o', '-u2', '-udfver102', "-lRHWINOS_$Data", "-bootdata:2#p0,e,b$etfs#pEF,e,b$efi", $IsoDir, $IsoFinal)
Remove-Item $IsoDir -Recurse -Force
$tamIso = (Get-Item $IsoFinal).Length
$sha = (Get-FileHash -Path $IsoFinal -Algorithm SHA256).Hash.ToUpper()
Write-Host ("ISO: {0}  {1:N0} bytes ({2:N2} GB)  SHA256 {3}" -f $NomeIso, $tamIso, ($tamIso / 1GB), $sha)

# ---------------------------------------------------------------------
Etapa 'Dividir em partes de 1,9 GB'
Get-ChildItem $Saida -ErrorAction SilentlyContinue | Remove-Item -Force
$buf = New-Object byte[] (16MB)
$partes = @()
$ent = [IO.File]::OpenRead($IsoFinal)
try {
    $i = 0
    while ($ent.Position -lt $ent.Length) {
        $i++
        $nome = 'RhWinOS.iso.{0:D3}' -f $i
        $sai = [IO.File]::Create((Join-Path $Saida $nome))
        try {
            [long]$resta = [Math]::Min([long]$TamParte, $ent.Length - $ent.Position)
            while ($resta -gt 0) {
                $n = $ent.Read($buf, 0, [int][Math]::Min([long]$buf.Length, $resta))
                if ($n -le 0) { break }
                $sai.Write($buf, 0, $n)
                $resta -= $n
            }
        } finally { $sai.Close() }
        $partes += $nome
    }
} finally { $ent.Close() }

# confere: o SHA256 das partes juntas tem que ser igual ao da ISO
$ih = [Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA256)
foreach ($p in $partes) {
    $fs = [IO.File]::OpenRead((Join-Path $Saida $p))
    try { while (($n = $fs.Read($buf, 0, $buf.Length)) -gt 0) { $ih.AppendData($buf, 0, $n) } } finally { $fs.Close() }
}
$shaPartes = ([BitConverter]::ToString($ih.GetHashAndReset())).Replace('-', '')
if ($shaPartes -ne $sha) { Erro "As partes não batem com a ISO ($shaPartes <> $sha)" }
Write-Host ("{0} partes, conferidas: SHA256 igual ao da ISO." -f $partes.Count)
Remove-Item $IsoFinal -Force

# ---------------------------------------------------------------------
Etapa 'JUNTAR.bat, LEIA-ME.txt, SHA256SUMS.txt'
$crlf = "`r`n"
$listaPartes = $partes -join ' '
$somaPartes = $partes -join ' + '
$bat = @(
    '@echo off'
    'setlocal EnableExtensions'
    'title RhWinOS - juntar as partes da ISO'
    'cd /d "%~dp0"'
    "set `"ISO=$NomeIso`""
    "set `"SHA=$sha`""
    'echo.'
    'echo  RhWinOS - juntando as partes da ISO'
    'echo  ==================================='
    "for %%P in ($listaPartes) do if not exist `"%%P`" goto :falta"
    'if exist "%ISO%" del /f /q "%ISO%"'
    'echo  Juntando as partes, pode levar alguns minutos...'
    "copy /b $somaPartes `"%ISO%`" >nul"
    'if errorlevel 1 goto :erro_copia'
    'if not exist "%ISO%" goto :erro_copia'
    'echo  Conferindo o SHA256 com o certutil...'
    'set "CALC="'
    'for /f "skip=1 delims=" %%H in (''certutil -hashfile "%ISO%" SHA256'') do if not defined CALC set "CALC=%%H"'
    'set "CALC=%CALC: =%"'
    'if /i not "%CALC%"=="%SHA%" goto :erro_sha'
    'echo.'
    'echo  OK! SHA256 confere.'
    'echo  Arquivo pronto: %ISO%'
    'echo  Agora grave no pendrive com o Rufus - veja o LEIA-ME.txt'
    'echo.'
    'pause'
    'exit /b 0'
    ':falta'
    'echo.'
    'echo  ERRO: falta pelo menos uma parte nesta pasta.'
    "echo  Coloque todas as partes - $listaPartes - na mesma pasta deste JUNTAR.bat."
    'goto :fim_erro'
    ':erro_copia'
    'echo.'
    'echo  ERRO ao juntar as partes. Confira se ha espaco livre no disco.'
    'goto :fim_erro'
    ':erro_sha'
    'echo.'
    'echo  ERRO: o SHA256 nao confere. Alguma parte veio corrompida.'
    'echo  Esperado: %SHA%'
    'echo  Obtido  : %CALC%'
    'echo  Baixe de novo as partes e rode o JUNTAR.bat outra vez.'
    ':fim_erro'
    'echo.'
    'pause'
    'exit /b 1'
) -join $crlf
[IO.File]::WriteAllText((Join-Path $Saida 'JUNTAR.bat'), $bat + $crlf, [Text.Encoding]::ASCII)

$livre = [math]::Ceiling(($tamIso * 2) / 1GB) + 1
$ptBR = [Globalization.CultureInfo]::GetCultureInfo('pt-BR')
$tamTxt = [string]::Format($ptBR, '{0:N2} GB ({1:N0} bytes)', ($tamIso / 1GB), $tamIso)
$leia = (Get-Content (Join-Path $Repo 'build\LEIA-ME.modelo.txt') -Raw -Encoding UTF8)
$leia = $leia.Replace('{DATA}', $Data).Replace('{ISO}', $NomeIso).Replace('{SHA256}', $sha).Replace('{PARTES}', ($partes -join ', ')).Replace('{TAMANHO}', $tamTxt).Replace('{LIVRE}', "$livre")
$leia = ($leia -replace "`r`n", "`n") -replace "`n", $crlf
[IO.File]::WriteAllText((Join-Path $Saida 'LEIA-ME.txt'), $leia, (New-Object System.Text.UTF8Encoding($true)))

$somas = @("$sha *$NomeIso")
foreach ($p in $partes) { $somas += ('{0} *{1}' -f (Get-FileHash (Join-Path $Saida $p) -Algorithm SHA256).Hash.ToUpper(), $p) }
[IO.File]::WriteAllText((Join-Path $Saida 'SHA256SUMS.txt'), (($somas -join $crlf) + $crlf), [Text.Encoding]::ASCII)

# notas do Release (markdown)
$edTxt = ($edicoes | ForEach-Object { "$($_.Nome)" }) -join ', '
$notas = @"
## RhWinOS Genérico $Data

Windows 11 pt-BR para jogos em qualquer PC (Intel, AMD ou NVIDIA).

- **ISO:** ``$NomeIso``
- **Tamanho:** $tamTxt
- **SHA256:** ``$sha``
- **Edições:** $edTxt
- **Partes:** $($partes -join ', ')

### Como usar
1. Baixe **todas** as partes ``RhWinOS.iso.0xx`` e o ``JUNTAR.bat`` para a mesma pasta.
2. Dê dois cliques no ``JUNTAR.bat`` (junta com ``copy /b`` e confere o SHA256 com ``certutil``).
3. Grave a ISO com o **Rufus**: GPT, UEFI, e na janela *Customize Windows installation* **desmarque todas as opções**.
4. Dê boot pelo pendrive. Detalhes no ``LEIA-ME.txt``.
"@
[IO.File]::WriteAllText((Join-Path $Logs 'notas-release.md'), $notas, (New-Object System.Text.UTF8Encoding($false)))

Get-ChildItem $Saida | Select-Object Name, Length | Format-Table -AutoSize | Out-Host

if ($env:GITHUB_OUTPUT) {
    Add-Content -Path $env:GITHUB_OUTPUT -Value "saida=$Saida"
    Add-Content -Path $env:GITHUB_OUTPUT -Value "notas=$(Join-Path $Logs 'notas-release.md')"
    Add-Content -Path $env:GITHUB_OUTPUT -Value "iso=$NomeIso"
    Add-Content -Path $env:GITHUB_OUTPUT -Value "sha=$sha"
    Add-Content -Path $env:GITHUB_OUTPUT -Value "tamanho=$tamIso"
    Add-Content -Path $env:GITHUB_OUTPUT -Value "data=$Data"
}
Write-Host '::endgroup::'
Write-Host ("Concluído em {0:hh\:mm\:ss}" -f $script:Relogio.Elapsed)
Stop-Transcript | Out-Null
