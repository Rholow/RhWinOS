# =====================================================================
# RhWinOS - componentes dos jogos e apps do kit (1o boot e "Instalar o que faltou")
#   1. VC++ 2005-2022, DirectX legado, .NET 6/8/9/10, XNA, OpenAL, Steam, 7-Zip (winget)
#      (.NET 3.5 ja vem ligado na imagem; aqui so confere)
#   2. Xbox, Gaming Services, Xbox Identity Provider, Game Bar (Microsoft Store)
#   3. Winhance (com RhWinOS.winhance), HelixSR, SCSKiller (NVIDIA/AMD), NVIDIA App (so NVIDIA)
# Cada item tenta ate 3 vezes (uma por login). Depois disso nao segura o 1o boot:
# o Verificar mostra o que faltou e o atalho "Instalar o que faltou" tenta de novo.
# Rodar direto (atalho):  Componentes.ps1 -Tudo
# Sem Winhanced, sem nada da ASUS/Acer.
# =====================================================================
param([switch]$Tudo)

if ($MyInvocation.InvocationName -ne '.') {
    $ErrorActionPreference = 'Continue'
    . (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
}

$RhMaxTentativas = 3

function Test-RhItemPendente([string]$Chave, [switch]$Forcar) {
    if ((Get-RhEstado $Chave) -eq 'ok') { return $false }
    if ($Forcar) { return $true }
    return ([int](Get-RhEstado "${Chave}_tentativas") -lt $RhMaxTentativas)
}

function Set-RhItemResultado([string]$Chave, [bool]$Ok) {
    if ($Ok) { Set-RhEstado $Chave 'ok'; return }
    $t = [int](Get-RhEstado "${Chave}_tentativas")
    Set-RhEstado "${Chave}_tentativas" ($t + 1)
    if ($t + 1 -ge $RhMaxTentativas) { Set-RhEstado $Chave 'falhou' }
}

# ---------------------------------------------------------------------
# Provas de instalacao (as mesmas do Verificar)
# ---------------------------------------------------------------------
function Get-RhProgramasInstalados {
    return @(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
                              'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
                              'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
             Where-Object { $_.DisplayName })
}

function Test-RhComponente($C, $Programas) {
    if ($C.Arquivo) { return (Test-Path (Join-Path $env:SystemRoot $C.Arquivo)) }
    if ($C.DotNet) {
        $p = Join-Path $env:ProgramFiles 'dotnet\shared\Microsoft.WindowsDesktop.App'
        return (@(Get-ChildItem -LiteralPath $p -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "$($C.DotNet).*" }).Count -gt 0)
    }
    if ($C.Prova) { return (@($Programas | Where-Object { "$($_.DisplayName)" -match $C.Prova }).Count -gt 0) }
    return $false
}

function Test-RhDotNet35 {
    try { return ((Get-WindowsOptionalFeature -Online -FeatureName NetFx3 -ErrorAction Stop).State -eq 'Enabled') } catch {
        return (Test-Path (Join-Path $env:SystemRoot 'Microsoft.NET\Framework\v2.0.50727\mscorlib.dll'))
    }
}

# ---------------------------------------------------------------------
# 1. Componentes (winget)
# ---------------------------------------------------------------------
function Install-RhComponentes([switch]$Forcar) {
    if (-not (Test-RhDotNet35)) {
        Write-RhLog '.NET 3.5 desligado: ligando (pela imagem ou pelo Windows Update)...' 'Cyan'
        $src = Join-Path $RhRaiz 'sxs'
        if (Test-Path $src) { $null = Invoke-RhComTempo -Arquivo 'dism.exe' -Argumentos "/Online /Enable-Feature /FeatureName:NetFx3 /All /LimitAccess /Source:`"$src`" /NoRestart /Quiet" -Minutos 30 }
        if (-not (Test-RhDotNet35)) { $null = Invoke-RhComTempo -Arquivo 'dism.exe' -Argumentos '/Online /Enable-Feature /FeatureName:NetFx3 /All /NoRestart /Quiet' -Minutos 30 }
        Write-RhLog (".NET 3.5: {0}" -f $(if (Test-RhDotNet35) { 'ligado' } else { 'ainda desligado' }))
    }
    $wg = Get-RhWinget
    if (-not $wg) { Write-RhLog 'winget ainda não está disponível; tento no próximo login.' 'Yellow'; return $false }
    $null = & $wg source update --disable-interactivity 2>&1
    $progs = Get-RhProgramasInstalados
    foreach ($c in $RhCfg.Componentes) {
        $chave = "Comp_$($c.Id)"
        if (Test-RhComponente $c $progs) { Set-RhEstado $chave 'ok'; continue }
        if (-not (Test-RhItemPendente $chave -Forcar:$Forcar)) { continue }
        Write-RhLog "Instalando $($c.Nome)..." 'Cyan'
        & $wg install --id $c.Id --exact --source winget --silent --scope machine --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
        $cod = $LASTEXITCODE
        if ($RhWingetOk -notcontains $cod) {
            # alguns pacotes nao aceitam --scope machine
            & $wg install --id $c.Id --exact --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
            $cod = $LASTEXITCODE
        }
        $ok = Test-RhComponente $c (Get-RhProgramasInstalados)
        if (-not $ok -and ($RhWingetOk -contains $cod) -and -not $c.Arquivo -and -not $c.DotNet) { $ok = $true }
        Write-RhLog ("  {0}: winget {1} -> {2}" -f $c.Nome, $cod, $(if ($ok) { 'OK' } else { 'falhou' })) $(if ($ok) { 'Green' } else { 'Yellow' })
        Set-RhItemResultado $chave $ok
    }
    Set-RhSteamBandeja
    return (Test-RhGrupoResolvido 'Comp_' @($RhCfg.Componentes | ForEach-Object { $_.Id }))
}

# Steam inicia escondida na bandeja
function Set-RhSteamBandeja {
    $exe = Join-Path (Get-RhPastaSteam) 'steam.exe'
    if (-not (Test-Path $exe)) { return }
    $null = & reg.exe add 'HKCU\Software\Microsoft\Windows\CurrentVersion\Run' /v Steam /t REG_SZ /d "`"$exe`" -silent" /f 2>&1
}

# ---------------------------------------------------------------------
# 2. Microsoft Store (Xbox, Gaming Services, Identity Provider, Game Bar)
# ---------------------------------------------------------------------
function Test-RhAppx([string]$Pacote) {
    if (@(Get-AppxPackage -AllUsers -Name $Pacote -ErrorAction SilentlyContinue).Count -gt 0) { return $true }
    return (@(Get-AppxPackage -Name $Pacote -ErrorAction SilentlyContinue).Count -gt 0)
}

function Install-RhLoja([switch]$Forcar) {
    $wg = Get-RhWinget
    if (-not $wg) { Write-RhLog 'winget ainda não está disponível; tento no próximo login.' 'Yellow'; return $false }
    Write-RhLog "winget: $wg"
    $null = & $wg source update --disable-interactivity 2>&1
    foreach ($a in $RhCfg.Loja) {
        $chave = "App_$($a.Pacote)"
        # Xbox e Gaming Services sempre passam pela Loja no 1o boot (versao nova); os outros so se faltar
        $essencial = $a.Pacote -in @('Microsoft.GamingApp', 'Microsoft.GamingServices')
        if ((Get-RhEstado $chave) -eq 'ok' -and -not $Forcar) { continue }
        if (-not $essencial -and (Test-RhAppx $a.Pacote) -and -not $Forcar) { Set-RhEstado $chave 'ok'; continue }
        if (-not $essencial -and -not (Test-RhItemPendente $chave -Forcar:$Forcar)) { continue }
        Write-RhLog "Instalando/atualizando $($a.Nome) pela Microsoft Store..." 'Cyan'
        & $wg install --id $a.Id --source msstore --exact --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
        $cod = $LASTEXITCODE
        Start-Sleep -Seconds 5
        $tem = Test-RhAppx $a.Pacote
        $ok = $tem -and (($RhWingetOk -contains $cod) -or [int](Get-RhEstado "${chave}_tentativas") -ge 2)
        Write-RhLog ("  {0}: winget {1} -> {2}" -f $a.Nome, $cod, $(if ($ok) { 'OK' } else { 'ainda não' })) $(if ($ok) { 'Green' } else { 'Yellow' })
        if ($essencial) {
            if ($ok) { Set-RhEstado $chave 'ok' } else { Set-RhEstado "${chave}_tentativas" ([int](Get-RhEstado "${chave}_tentativas") + 1) }
        } else { Set-RhItemResultado $chave $ok }
    }
    # app Xbox nao abre sozinho no login
    $null = & reg.exe add 'HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\Microsoft.GamingApp_8wekyb3d8bbwe\Xbox.App.Tasks.FullTrustComponent' /v State /t REG_DWORD /d 1 /f 2>&1
    $essOk = ((Get-RhEstado 'App_Microsoft.GamingApp') -eq 'ok') -and ((Get-RhEstado 'App_Microsoft.GamingServices') -eq 'ok')
    $outros = @($RhCfg.Loja | Where-Object { $_.Pacote -notin @('Microsoft.GamingApp', 'Microsoft.GamingServices') } | ForEach-Object { $_.Pacote })
    return ($essOk -and (Test-RhGrupoResolvido 'App_' $outros))
}

# Todos os itens do grupo estao "ok" ou "falhou" (esgotou as tentativas)?
function Test-RhGrupoResolvido([string]$Prefixo, [string[]]$Itens) {
    foreach ($i in $Itens) {
        $e = Get-RhEstado "$Prefixo$i"
        if ($e -ne 'ok' -and $e -ne 'falhou') { return $false }
    }
    return $true
}

# ---------------------------------------------------------------------
# 3. Apps do kit
# ---------------------------------------------------------------------
function Test-RhAppKit([string]$Nome) {
    switch ($Nome) {
        'Winhance'  { return (Test-Path (Join-Path $env:ProgramFiles 'Winhance\Winhance.exe')) -or (@(Get-RhProgramasInstalados | Where-Object { $_.DisplayName -match '(?i)^Winhance' }).Count -gt 0) }
        'HelixSR'   { return (@(Get-RhProgramasInstalados | Where-Object { $_.DisplayName -match '(?i)helix\s*sr' }).Count -gt 0) -or
                             (@(Get-ChildItem -Path (Join-Path $env:ProgramFiles 'HelixSR*'), (Join-Path $env:LOCALAPPDATA 'Programs\HelixSR*') -Include '*.exe', '*.ps1', '*.bat', '*.cmd' -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1).Count -gt 0) }
        'SCSKiller' { return (@(Get-RhProgramasInstalados | Where-Object { $_.DisplayName -match '(?i)scskiller' }).Count -gt 0) -or
                             (@(Get-ChildItem -Path (Join-Path $env:ProgramFiles 'SCSKiller*'), (Join-Path $env:LOCALAPPDATA 'Programs\SCSKiller*') -Filter '*.exe' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1).Count -gt 0) }
        'NvidiaApp' { return (@(Get-RhProgramasInstalados | Where-Object { $_.DisplayName -match '(?i)^NVIDIA app' }).Count -gt 0) -or
                             (Test-Path (Join-Path $env:ProgramFiles 'NVIDIA Corporation\NVIDIA app')) }
    }
    return $false
}

# Em quais PCs cada app entra
function Test-RhAppSuportado([string]$Nome) {
    switch ($Nome) {
        'Winhance'  { return $true }
        'HelixSR'   { return (Test-RhTemPlaca 'NVIDIA') -or (Test-RhTemPlaca 'AMD') -or (Test-RhIntelArc) }
        'SCSKiller' { return (Test-RhTemPlaca 'NVIDIA') -or (Test-RhTemPlaca 'AMD') }
        'NvidiaApp' { return (Test-RhTemPlaca 'NVIDIA') }
    }
    return $false
}

function Install-RhAppGitHub([string]$Nome, [switch]$Atualizar) {
    $a = $RhCfg.Apps[$Nome]
    $rel = Get-RhReleaseGitHub $a.Repo
    if (-not $rel) { return $false }
    $tag = [string]$rel.tag_name
    if ($Atualizar -and (Get-RhEstado "App_${Nome}_versao") -eq $tag -and (Test-RhAppKit $Nome)) { Write-RhLog "$Nome já está na versão $tag."; return $true }
    $assets = @($rel.assets)
    $escolha = @($assets | Where-Object { $_.name -match $a.Asset -and $_.name -notmatch '(?i)arm64|linux|mac|\.appimage|\.deb' } | Select-Object -First 1)
    if ($escolha.Count -eq 0 -and $a.Zip) { $escolha = @($assets | Where-Object { $_.name -match $a.Zip } | Select-Object -First 1) }
    if ($escolha.Count -eq 0) { Write-RhLog "$Nome : nenhum instalador Windows no release $tag." 'Yellow'; return $false }
    $as = $escolha[0]
    $sha = ''
    if ("$($as.digest)" -match '^sha256:([0-9a-fA-F]{64})$') { $sha = $Matches[1] }
    $arq = Join-Path $RhCache ("apps\{0}" -f $as.name)
    if (-not (Get-RhArquivoWeb -Url $as.browser_download_url -Destino $arq -Sha256 $sha)) { return $false }
    $argsInno = ''
    if ($Nome -eq 'Winhance') { $argsInno = '/MERGETASKS="regularinstall\desktopicon,regularinstall\startmenuicon"' }
    $ok = Install-RhPacoteBaixado -Arquivo $arq -Nome $Nome -ArgsInno $argsInno
    Remove-Item $arq -Force -ErrorAction SilentlyContinue
    if ($ok -or (Test-RhAppKit $Nome)) { Set-RhEstado "App_${Nome}_versao" $tag; return $true }
    return $false
}

function Install-RhNvidiaApp {
    $url = $null
    try {
        $html = (Invoke-WebRequest -Uri 'https://www.nvidia.com/en-us/software/nvidia-app/' -UseBasicParsing -UserAgent $RhUA -TimeoutSec 60 -ErrorAction Stop).Content
        $m = [regex]::Match($html, 'https://us\.download\.nvidia\.com/nvapp/client/[\d.]+/x64/NVIDIA_app_v[\d.]+_x64\.exe')
        if (-not $m.Success) { $m = [regex]::Match($html, 'https://us\.download\.nvidia\.com/nvapp/client/[\d.]+/NVIDIA_app_v[\d.]+\.exe') }
        if ($m.Success) { $url = $m.Value }
    } catch {}
    if (-not $url) {
        # reserva: link resolvido na montagem da ISO
        try { $url = (Get-Content (Join-Path $RhDados 'apps.json') -Raw | ConvertFrom-Json).NvidiaApp } catch {}
    }
    if (-not $url) { Write-RhLog 'NVIDIA App: link oficial não encontrado.' 'Yellow'; return $false }
    $arq = Join-Path $RhCache 'apps\NVIDIA_app.exe'
    if (-not (Get-RhArquivoWeb -Url $url -Destino $arq)) { return $false }
    $sig = Get-AuthenticodeSignature -FilePath $arq
    if ($sig.Status -ne 'Valid' -or "$($sig.SignerCertificate.Subject)" -notmatch 'NVIDIA') {
        Write-RhLog "NVIDIA App: assinatura inválida ($($sig.Status)). Não instalei." 'Red'
        Remove-Item $arq -Force -ErrorAction SilentlyContinue
        return $false
    }
    $c = Invoke-RhComTempo -Arquivo $arq -Argumentos '-s -noreboot -noeula' -Minutos 30
    Write-RhLog "NVIDIA App: instalador terminou com código $c."
    Remove-Item $arq -Force -ErrorAction SilentlyContinue
    return (Test-RhAppKit 'NvidiaApp')
}

function Install-RhApp([string]$Nome, [switch]$Atualizar) {
    if ($Nome -eq 'NvidiaApp') { return (Install-RhNvidiaApp) }
    $a = $RhCfg.Apps[$Nome]
    $ok = $false
    # SCSKiller: a winget ja sabe o modo silencioso do instalador; o resto vem do GitHub oficial
    if ($a.Winget -and $Nome -eq 'SCSKiller') {
        $wg = Get-RhWinget -Tentativas 4
        if ($wg) {
            $acao = if ($Atualizar) { 'upgrade' } else { 'install' }
            & $wg $acao --id $a.Winget --exact --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
            $ok = (Test-RhAppKit $Nome) -and ($RhWingetOk -contains $LASTEXITCODE)
        }
    }
    if (-not $ok) { $ok = Install-RhAppGitHub $Nome -Atualizar:$Atualizar }
    if (-not $ok -and $a.Winget -and $Nome -ne 'SCSKiller') {
        $wg = Get-RhWinget -Tentativas 4
        if ($wg) {
            & $wg install --id $a.Winget --exact --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
            $ok = Test-RhAppKit $Nome
        }
    }
    return ($ok -or (Test-RhAppKit $Nome))
}

# Configuracao RhWinOS.winhance: fica pronta na pasta "RhWinOS - Ajustes" e em Documentos.
# O Winhance nao tem modo de linha de comando para aplicar configuracao: no app, Importar
# configuracao > RhWinOS.winhance. (Os ajustes importantes o proprio RhWinOS ja aplica.)
function Copy-RhWinhanceConfig {
    $orig = Join-Path $RhRaiz 'RhWinOS.winhance'
    if (-not (Test-Path $orig)) { return }
    $pasta = Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) 'RhWinOS - Ajustes'
    if (Test-Path $pasta) { Copy-Item $orig (Join-Path $pasta 'RhWinOS.winhance') -Force -ErrorAction SilentlyContinue }
    $docs = [Environment]::GetFolderPath('MyDocuments')
    if ($docs -and (Test-Path $docs)) { Copy-Item $orig (Join-Path $docs 'RhWinOS.winhance') -Force -ErrorAction SilentlyContinue }
}

function Install-RhApps([switch]$Forcar) {
    foreach ($nome in @('Winhance', 'HelixSR', 'SCSKiller', 'NvidiaApp')) {
        $chave = "Kit_$nome"
        if (-not (Test-RhAppSuportado $nome)) { Set-RhEstado $chave 'nao-suportado'; continue }
        if (Test-RhAppKit $nome) { Set-RhEstado $chave 'ok'; continue }
        if (-not (Test-RhItemPendente $chave -Forcar:$Forcar)) { continue }
        Write-RhLog "Instalando $nome..." 'Cyan'
        $ok = $false
        try { $ok = (Install-RhApp $nome) -and (Test-RhAppKit $nome) } catch { Write-RhLog "$nome : $($_.Exception.Message)" 'Red' }
        Write-RhLog ("  {0}: {1}" -f $nome, $(if ($ok) { 'OK' } else { 'falhou' })) $(if ($ok) { 'Green' } else { 'Yellow' })
        Set-RhItemResultado $chave $ok
    }
    Copy-RhWinhanceConfig
    foreach ($nome in @('Winhance', 'HelixSR', 'SCSKiller', 'NvidiaApp')) {
        $e = Get-RhEstado "Kit_$nome"
        if ($e -ne 'ok' -and $e -ne 'falhou' -and $e -ne 'nao-suportado') { return $false }
    }
    return $true
}

# ---------------------------------------------------------------------
# Rodado direto pelo atalho "Instalar o que faltou (apps e bibliotecas)"
# ---------------------------------------------------------------------
if ($MyInvocation.InvocationName -ne '.' -and $Tudo) {
    Assert-RhElevado $PSCommandPath '-Tudo'
    Set-RhLog 'Componentes.log'
    try { $Host.UI.RawUI.WindowTitle = 'RhWinOS - instalando o que faltou' } catch {}
    Write-RhLog 'Instalando o que faltou (apps e bibliotecas)...' 'Cyan'
    foreach ($k in @('Comp_', 'App_', 'Kit_')) {
        # zera as tentativas de quem falhou, para tentar de novo
        try {
            $p = Get-ItemProperty -Path $RhEstado -ErrorAction Stop
            foreach ($n in $p.PSObject.Properties.Name) {
                if ($n -like "$k*" -and ($n -like '*_tentativas' -or "$($p.$n)" -eq 'falhou')) { Remove-ItemProperty -Path $RhEstado -Name $n -ErrorAction SilentlyContinue }
            }
        } catch {}
    }
    $a = Install-RhComponentes -Forcar
    $b = Install-RhLoja -Forcar
    $c = Install-RhApps -Forcar
    $msg = if ($a -and $b -and $c) { 'Pronto: apps e bibliotecas instalados.' } else { 'Terminei, mas algo ainda falhou (veja o Verificar e C:\RhWinOS\logs\Componentes.log).' }
    Write-RhLog $msg
    $null = Show-RhAviso $msg 'RhWinOS'
}
