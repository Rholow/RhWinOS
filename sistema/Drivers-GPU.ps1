# =====================================================================
# RhWinOS - item 4: placa de video descoberta sozinha no 1o boot.
# Le o ID de hardware (PCI\VEN_xxxx&DEV_yyyy) e baixa o driver oficial:
#   Intel  -> catalogo oficial do Intel Driver & Support Assistant
#   NVIDIA -> servico oficial de busca de drivers da NVIDIA
#   AMD    -> pagina oficial de drivers da AMD (Adrenalin)
# Antes de instalar confere se o ID da placa esta dentro do INF do pacote.
# Se o fabricante falhar, usa o Windows Update (driver do fabricante).
# Requer Comum.ps1 carregado.
# =====================================================================

$RhUA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
$Rh7z = Join-Path $RhRaiz 'bin\7z.exe'

function Get-RhGPUs {
    $lista = @()
    $itens = Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object {
        $_.PNPDeviceID -like 'PCI\VEN_*' -and (
            $_.PNPClass -eq 'Display' -or
            (@($_.CompatibleID) -match '^PCI\\CC_03').Count -gt 0
        )
    }
    foreach ($d in $itens) {
        if ($d.PNPDeviceID -match 'VEN_([0-9A-Fa-f]{4})&DEV_([0-9A-Fa-f]{4})') {
            $ven = $Matches[1].ToUpper(); $dev = $Matches[2].ToUpper()
            $fab = switch ($ven) { '8086' { 'Intel' } '1002' { 'AMD' } '1022' { 'AMD' } '10DE' { 'NVIDIA' } default { '' } }
            if (-not $fab) { continue }
            $lista += [pscustomobject]@{
                Fabricante = $fab; Ven = $ven; Dev = $dev
                Instancia  = $d.PNPDeviceID; Nome = $d.Name
            }
        }
    }
    return ,$lista
}

function Get-RhDriverAtual([string]$Instancia) {
    $r = [pscustomobject]@{ Fornecedor = ''; Versao = ''; Ok = $false }
    try {
        $props = Get-PnpDeviceProperty -InstanceId $Instancia -KeyName 'DEVPKEY_Device_DriverProvider', 'DEVPKEY_Device_DriverVersion' -ErrorAction Stop
        foreach ($p in $props) {
            if ($p.KeyName -eq 'DEVPKEY_Device_DriverProvider') { $r.Fornecedor = "$($p.Data)" }
            if ($p.KeyName -eq 'DEVPKEY_Device_DriverVersion') { $r.Versao = "$($p.Data)" }
        }
    } catch {}
    return $r
}

function Test-RhDriverDoFabricante($Gpu) {
    $d = Get-RhDriverAtual $Gpu.Instancia
    $padrao = switch ($Gpu.Fabricante) { 'Intel' { 'Intel' } 'AMD' { 'Advanced Micro Devices|AMD|ATI' } 'NVIDIA' { 'NVIDIA' } }
    return ($d.Fornecedor -match $padrao)
}

function Test-RhNotebook {
    try {
        $tipos = @((Get-CimInstance Win32_SystemEnclosure -ErrorAction Stop).ChassisTypes)
        if (($tipos | Where-Object { $_ -in 8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32 }).Count -gt 0) { return $true }
    } catch {}
    try { if (@(Get-CimInstance Win32_Battery -ErrorAction Stop).Count -gt 0) { return $true } } catch {}
    return $false
}

function Get-RhDownload {
    param([string]$Url, [string]$Destino, [string]$Referer = '', [string]$Sha1 = '')
    if (Test-Path $Destino) {
        if (-not $Sha1) { return $true }
        if ((Get-FileHash -Path $Destino -Algorithm SHA1).Hash -eq $Sha1.ToUpper()) { return $true }
        Remove-Item $Destino -Force -ErrorAction SilentlyContinue
    }
    $parcial = "$Destino.part"
    $pasta = Split-Path -Parent $Destino
    if (-not (Test-Path $pasta)) { New-Item -ItemType Directory -Path $pasta -Force | Out-Null }
    $base = @('-L', '--fail', '--retry', '5', '--retry-delay', '10', '--connect-timeout', '30', '-#', '-A', $RhUA, '-o', $parcial)
    if ($Referer) { $base += @('-e', $Referer) }
    Write-RhLog "Baixando: $Url"
    $codigo = 1
    if (Test-Path $parcial) {
        # continua um download interrompido no login anterior
        & curl.exe @base -C - $Url
        $codigo = $LASTEXITCODE
        if ($codigo -ne 0) { Remove-Item $parcial -Force -ErrorAction SilentlyContinue }
    }
    if ($codigo -ne 0) {
        & curl.exe @base $Url
        $codigo = $LASTEXITCODE
    }
    if ($codigo -ne 0 -or -not (Test-Path $parcial)) {
        Write-RhLog "Falha no download (curl $codigo)." 'Red'
        return $false
    }
    Move-Item -Path $parcial -Destination $Destino -Force
    if ($Sha1) {
        $h = (Get-FileHash -Path $Destino -Algorithm SHA1).Hash
        if ($h -ne $Sha1.ToUpper()) {
            Write-RhLog "Arquivo corrompido (SHA1 $h). Apagando." 'Red'
            Remove-Item $Destino -Force -ErrorAction SilentlyContinue
            return $false
        }
    }
    return $true
}

function Expand-RhPacote([string]$Arquivo, [string]$Pasta) {
    if (Test-Path $Pasta) { Remove-Item $Pasta -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Path $Pasta -Force | Out-Null
    if (-not (Test-Path $Rh7z)) { Write-RhLog '7-Zip não encontrado.' 'Red'; return $false }
    Write-RhLog "Extraindo $(Split-Path -Leaf $Arquivo)..."
    $null = & $Rh7z x -y "-o$Pasta" $Arquivo 2>&1
    return ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 1)
}

function Test-RhInfTemDispositivo([string]$Pasta, [string]$Ven, [string]$Dev) {
    $alvo = "VEN_$Ven&DEV_$Dev"
    $infs = Get-ChildItem -Path $Pasta -Recurse -Filter '*.inf' -ErrorAction SilentlyContinue
    foreach ($f in $infs) {
        try {
            $t = [IO.File]::ReadAllText($f.FullName)
            if ($t.IndexOf($alvo, [StringComparison]::OrdinalIgnoreCase) -ge 0) { return $f.FullName }
        } catch {}
    }
    return $null
}

function Invoke-RhInstalador([string]$Exe, [string[]]$Argumentos, [int]$Minutos = 60) {
    Write-RhLog "Instalando: $(Split-Path -Leaf $Exe) $($Argumentos -join ' ')"
    try {
        $p = Start-Process -FilePath $Exe -ArgumentList $Argumentos -PassThru -ErrorAction Stop
        if (-not $p.WaitForExit($Minutos * 60000)) {
            Write-RhLog 'Instalador passou do tempo limite.' 'Yellow'
            return -999
        }
        Write-RhLog "Instalador terminou com código $($p.ExitCode)."
        return $p.ExitCode
    } catch {
        Write-RhLog "Erro ao iniciar instalador: $($_.Exception.Message)" 'Red'
        return -998
    }
}

function Install-RhInfDireto([string]$Inf) {
    Write-RhLog "Instalando só o driver (pnputil): $(Split-Path -Leaf $Inf)"
    $null = & pnputil.exe /add-driver $Inf /install 2>&1
    return $LASTEXITCODE
}

function Get-RhFallback {
    $arq = Join-Path $RhDados 'drivers.json'
    if (Test-Path $arq) { try { return (Get-Content $arq -Raw -Encoding UTF8 | ConvertFrom-Json) } catch {} }
    return $null
}

# ------------------------------- INTEL -------------------------------
function Get-RhCatalogoIntel {
    $zip = Join-Path $RhCache 'intel-dsa.zip'
    $pasta = Join-Path $RhCache 'intel-dsa'
    $ok = $false
    try {
        Invoke-WebRequest -Uri 'https://dsadata.intel.com/data/en' -OutFile $zip -UseBasicParsing -UserAgent $RhUA -TimeoutSec 120 -ErrorAction Stop
        $ok = $true
    } catch {
        Write-RhLog 'Catálogo da Intel indisponível agora; usando a cópia que veio na ISO.' 'Yellow'
        $copia = Join-Path $RhDados 'intel-dsa.zip'
        if (Test-Path $copia) { Copy-Item $copia $zip -Force; $ok = $true }
    }
    if (-not $ok) { return @() }
    if (Test-Path $pasta) { Remove-Item $pasta -Recurse -Force -ErrorAction SilentlyContinue }
    try { Expand-Archive -Path $zip -DestinationPath $pasta -Force } catch { return @() }
    $json = Join-Path $pasta 'software-configurations.json'
    if (-not (Test-Path $json)) { return @() }
    return @(Get-Content $json -Raw -Encoding UTF8 | ConvertFrom-Json)
}

function Install-RhIntel($Gpu, [hashtable]$JaInstalados) {
    $alvo = "VEN_8086&DEV_$($Gpu.Dev)"
    $cat = Get-RhCatalogoIntel
    $cands = @()
    foreach ($e in $cat) {
        if ("$($e.Name)" -match '(?i)\bPro\b|Historical|Radeon|Vega') { continue }
        $graf = @($e.Components | Where-Object { $_.Category -eq 'Graphics' })
        if ($graf.Count -eq 0) { continue }
        $bate = $false
        foreach ($c in $graf) {
            foreach ($v in @($c.DetectionValues)) {
                if ($v -eq $alvo -or $v -like "$alvo&*") { $bate = $true; break }
            }
            if ($bate) { break }
        }
        if (-not $bate) { continue }
        $arq = @($e.Files | Where-Object { $_.Url -like '*.exe' -and ((@($_.OperatingSystems) -join ' ') -match 'windows-11') }) | Select-Object -First 1
        if (-not $arq) { continue }
        $cands += [pscustomobject]@{ Data = [datetime]$e.DisplayReleaseDate; Nome = $e.Name; Versao = $e.Version; Url = $arq.Url; Sha1 = $arq.Hash }
    }
    if ($cands.Count -eq 0) {
        Write-RhLog "Intel $($Gpu.Dev): nenhum driver Intel atual para esta placa (muito antiga?)." 'Yellow'
        return $false
    }
    $esc = $cands | Sort-Object Data -Descending | Select-Object -First 1
    Write-RhLog "Intel $($Gpu.Dev): $($esc.Nome) versão $($esc.Versao)" 'Cyan'
    if ($JaInstalados.ContainsKey($esc.Url)) { return $true }
    $arquivo = Join-Path $RhCache ('intel\' + (Split-Path -Leaf $esc.Url))
    if (-not (Get-RhDownload -Url $esc.Url -Destino $arquivo -Sha1 $esc.Sha1)) { return $false }
    $codigo = Invoke-RhInstalador -Exe $arquivo -Argumentos @('-s', '-o')
    Start-Sleep -Seconds 10
    if (Test-RhDriverDoFabricante $Gpu) { $JaInstalados[$esc.Url] = $true; return $true }
    # reserva: extrai e instala so o driver
    $pasta = Join-Path $RhCache 'intel\x'
    if (Expand-RhPacote $arquivo $pasta) {
        $inf = Test-RhInfTemDispositivo $pasta '8086' $Gpu.Dev
        if ($inf) { $null = Install-RhInfDireto $inf }
    }
    Remove-Item $pasta -Recurse -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 5
    $ok = Test-RhDriverDoFabricante $Gpu
    if ($ok) { $JaInstalados[$esc.Url] = $true }
    return $ok
}

# ------------------------------- NVIDIA ------------------------------
# psid/pfid de referencia (servico oficial da NVIDIA) por geracao:
#   atual: Turing ou mais nova (DEV >= 1E00)  -> RTX 5090 / RTX 5090 Laptop
#   r580 : Maxwell, Pascal, Volta (1340-1DFF) -> GTX 1060 / MX150
#   r470 : Kepler (< 1340)                   -> GTX 760
$RhNvRef = @{
    atual = @{ desktop = @(131, 1066); notebook = @(133, 1073) }
    r580  = @{ desktop = @(101, 817);  notebook = @(104, 853) }
    r470  = @{ desktop = @(95, 703);   notebook = @(95, 703) }
}

function Get-RhUrlNvidia([int]$Psid, [int]$Pfid) {
    $u = "https://gfwsl.geforce.com/services_toolkit/services/com/nvidia/services/AjaxDriverService.php?func=DriverManualLookup&psid=$Psid&pfid=$Pfid&osID=57&languageCode=1033&isWHQL=1&dch=1&sort1=0&numberOfResults=1"
    try {
        $r = Invoke-WebRequest -Uri $u -UseBasicParsing -UserAgent $RhUA -TimeoutSec 60 -ErrorAction Stop
        $j = $r.Content | ConvertFrom-Json
        $info = $j.IDS[0].downloadInfo
        return [uri]::UnescapeDataString("$($info.DownloadURL)")
    } catch { return $null }
}

function Install-RhNvidia($Gpu, [hashtable]$JaInstalados) {
    $n = [Convert]::ToInt32($Gpu.Dev, 16)
    $ramos = if ($n -ge 0x1E00) { @('atual', 'r580') } elseif ($n -ge 0x1340) { @('r580', 'atual') } else { @('r470') }
    $nb = Test-RhNotebook
    $fb = Get-RhFallback
    $urls = New-Object System.Collections.Generic.List[string]
    foreach ($ramo in $ramos) {
        $ordem = if ($nb) { @('notebook', 'desktop') } else { @('desktop', 'notebook') }
        foreach ($tipo in $ordem) {
            $ref = $RhNvRef[$ramo][$tipo]
            $url = Get-RhUrlNvidia $ref[0] $ref[1]
            if (-not $url -and $fb -and $fb.nvidia -and $fb.nvidia.$ramo) { $url = "$($fb.nvidia.$ramo.$tipo)" }
            if ($url) {
                if (-not $urls.Contains($url)) { $urls.Add($url) }
                # a mesma versao existe em -desktop- e -notebook-
                $outra = if ($url -match '-desktop-') { $url -replace '-desktop-', '-notebook-' } else { $url -replace '-notebook-', '-desktop-' }
                if (-not $urls.Contains($outra)) { $urls.Add($outra) }
            }
        }
    }
    foreach ($url in $urls) {
        $arquivo = Join-Path $RhCache ('nvidia\' + (Split-Path -Leaf $url))
        if (-not (Get-RhDownload -Url $url -Destino $arquivo)) { continue }
        $pasta = Join-Path $RhCache 'nvidia\x'
        if (-not (Expand-RhPacote $arquivo $pasta)) { continue }
        $inf = Test-RhInfTemDispositivo $pasta '10DE' $Gpu.Dev
        if (-not $inf) {
            Write-RhLog "NVIDIA $($Gpu.Dev): este pacote não traz a placa; tentando outro." 'Yellow'
            Remove-Item $pasta -Recurse -Force -ErrorAction SilentlyContinue
            Remove-Item $arquivo -Force -ErrorAction SilentlyContinue
            continue
        }
        Write-RhLog "NVIDIA $($Gpu.Dev): pacote $(Split-Path -Leaf $url)" 'Cyan'
        $setup = Join-Path $pasta 'setup.exe'
        $null = Invoke-RhInstalador -Exe $setup -Argumentos @('-s', '-noreboot', '-noeula', '-nofinish', '-nosplash')
        Start-Sleep -Seconds 10
        if (-not (Test-RhDriverDoFabricante $Gpu)) { $null = Install-RhInfDireto $inf; Start-Sleep -Seconds 5 }
        Remove-Item $pasta -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-RhDriverDoFabricante $Gpu) { $JaInstalados[$url] = $true; return $true }
    }
    return $false
}

# -------------------------------- AMD --------------------------------
# GCN (Polaris/Vega/Ryzen com Vega): pacote "vega-polaris". RDNA: pacote principal.
function Test-RhAmdLegado([string]$Dev) {
    $n = [Convert]::ToInt32($Dev, 16)
    if ($n -ge 0x67C0 -and $n -le 0x67FF) { return $true }
    if ($n -ge 0x6980 -and $n -le 0x699F) { return $true }
    if ($n -ge 0x6860 -and $n -le 0x687F) { return $true }
    if ($n -ge 0x66A0 -and $n -le 0x66AF) { return $true }
    return ($Dev -in @('6FDF', '694C', '694E', '694F', '15D8', '15DD', '15E7', '1636', '1638', '164C'))
}

function Get-RhUrlsAmd {
    $r = @{ rdna = $null; legado = $null }
    $paginas = @(
        'https://www.amd.com/en/support/downloads/drivers.html/graphics/radeon-rx/radeon-rx-9000-series/amd-radeon-rx-9070-xt.html',
        'https://www.amd.com/en/support/downloads/drivers.html/processors/ryzen/ryzen-5000-series/amd-ryzen-5-5500u.html',
        'https://www.amd.com/en/support/downloads/drivers.html/graphics/radeon-rx/radeon-rx-7000-series/amd-radeon-rx-7600.html'
    )
    foreach ($p in $paginas) {
        try {
            $t = (Invoke-WebRequest -Uri $p -UseBasicParsing -UserAgent $RhUA -TimeoutSec 60 -ErrorAction Stop).Content
            foreach ($m in [regex]::Matches($t, 'https://drivers\.amd\.com/drivers/whql-amd-software-adrenalin-edition-[^"''<>\s]+?\.exe')) {
                $u = $m.Value
                if ($u -match '(?i)vega|polaris') { if (-not $r.legado) { $r.legado = $u } }
                else { if (-not $r.rdna) { $r.rdna = $u } }
            }
        } catch {}
        if ($r.rdna -and $r.legado) { break }
    }
    $fb = Get-RhFallback
    if ($fb -and $fb.amd) {
        if (-not $r.rdna -and $fb.amd.rdna) { $r.rdna = "$($fb.amd.rdna)" }
        if (-not $r.legado -and $fb.amd.legado) { $r.legado = "$($fb.amd.legado)" }
    }
    return $r
}

function Install-RhAmd($Gpu, [hashtable]$JaInstalados) {
    $u = Get-RhUrlsAmd
    $ordem = if (Test-RhAmdLegado $Gpu.Dev) { @($u.legado, $u.rdna) } else { @($u.rdna, $u.legado) }
    foreach ($url in $ordem) {
        if (-not $url) { continue }
        if ($JaInstalados.ContainsKey($url) -and (Test-RhDriverDoFabricante $Gpu)) { return $true }
        $arquivo = Join-Path $RhCache ('amd\' + (Split-Path -Leaf $url))
        if (-not (Get-RhDownload -Url $url -Destino $arquivo -Referer 'https://www.amd.com/')) { continue }
        $pasta = Join-Path $RhCache 'amd\x'
        if (-not (Expand-RhPacote $arquivo $pasta)) { continue }
        $inf = Test-RhInfTemDispositivo $pasta '1002' $Gpu.Dev
        if (-not $inf) {
            Write-RhLog "AMD $($Gpu.Dev): este pacote não traz a placa; tentando o outro." 'Yellow'
            Remove-Item $pasta -Recurse -Force -ErrorAction SilentlyContinue
            Remove-Item $arquivo -Force -ErrorAction SilentlyContinue
            continue
        }
        Write-RhLog "AMD $($Gpu.Dev): pacote $(Split-Path -Leaf $url)" 'Cyan'
        $setup = Get-ChildItem -Path $pasta -Filter 'Setup.exe' -Recurse -ErrorAction SilentlyContinue | Sort-Object { $_.FullName.Length } | Select-Object -First 1
        if ($setup) {
            $null = Invoke-RhInstalador -Exe $setup.FullName -Argumentos @('-INSTALL', '-LOG', (Join-Path $RhLogs 'amd-install.log'))
            Start-Sleep -Seconds 10
        }
        if (-not (Test-RhDriverDoFabricante $Gpu)) { $null = Install-RhInfDireto $inf; Start-Sleep -Seconds 5 }
        Remove-Item $pasta -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-RhDriverDoFabricante $Gpu) { $JaInstalados[$url] = $true; return $true }
    }
    return $false
}

# --------------------------- Windows Update --------------------------
function Install-RhDriverWindowsUpdate {
    Write-RhLog 'Procurando driver de vídeo no Windows Update (reserva)...'
    try {
        $sessao = New-Object -ComObject Microsoft.Update.Session
        $busca = $sessao.CreateUpdateSearcher()
        try {
            $sm = New-Object -ComObject Microsoft.Update.ServiceManager
            $null = $sm.AddService2('7971f918-a847-4430-9279-4a52d1efe18d', 7, '')
            $busca.ServerSelection = 3
            $busca.ServiceID = '7971f918-a847-4430-9279-4a52d1efe18d'
        } catch {}
        $res = $busca.Search("IsInstalled=0 and Type='Driver'")
        $col = New-Object -ComObject Microsoft.Update.UpdateColl
        foreach ($up in $res.Updates) {
            if ("$($up.DriverClass)" -match '(?i)display') {
                if (-not $up.EulaAccepted) { $up.AcceptEula() }
                $null = $col.Add($up)
                Write-RhLog "  WU: $($up.Title)"
            }
        }
        if ($col.Count -eq 0) { Write-RhLog '  WU: nenhum driver de vídeo pendente.'; return $false }
        $dl = $sessao.CreateUpdateDownloader(); $dl.Updates = $col; $null = $dl.Download()
        $ins = $sessao.CreateUpdateInstaller(); $ins.Updates = $col; $r = $ins.Install()
        Write-RhLog "  WU: resultado $($r.ResultCode)"
        return ($r.ResultCode -eq 2 -or $r.ResultCode -eq 3)
    } catch {
        Write-RhLog "  WU indisponível: $($_.Exception.Message)" 'Yellow'
        return $false
    }
}

# ------------------------------ Principal ----------------------------
function Install-RhDriversGPU {
    $gpus = Get-RhGPUs
    if ($gpus.Count -eq 0) {
        Write-RhLog 'Nenhuma placa de vídeo Intel/AMD/NVIDIA encontrada.' 'Yellow'
        return $true
    }
    $ja = @{}
    $tudoOk = $true
    foreach ($g in $gpus) {
        $chave = "GPU_$($g.Ven)_$($g.Dev)"
        $estado = Get-RhEstado $chave
        Write-RhLog ("Placa: {0} [{1} DEV_{2}]  {3}" -f $g.Fabricante, $g.Ven, $g.Dev, $g.Nome) 'Cyan'
        if ("$estado" -like 'ok*' -and (Test-RhDriverDoFabricante $g)) {
            Write-RhLog '  Driver oficial já instalado.' 'Green'
            continue
        }
        $tent = [int](Get-RhEstado "$($chave)_tentativas")
        Set-RhEstado "$($chave)_tentativas" ($tent + 1)
        $ok = $false
        try {
            switch ($g.Fabricante) {
                'Intel'  { $ok = Install-RhIntel  $g $ja }
                'NVIDIA' { $ok = Install-RhNvidia $g $ja }
                'AMD'    { $ok = Install-RhAmd    $g $ja }
            }
        } catch {
            Write-RhLog "  Erro: $($_.Exception.Message)" 'Red'
        }
        if (-not $ok -and -not (Test-RhDriverDoFabricante $g)) {
            $null = Install-RhDriverWindowsUpdate
        }
        $d = Get-RhDriverAtual $g.Instancia
        if ($ok) {
            Set-RhEstado $chave "ok:$($d.Versao)"
            Write-RhLog "  OK: $($d.Fornecedor) $($d.Versao)" 'Green'
        } elseif ((Test-RhDriverDoFabricante $g) -and ($tent + 1) -ge 3) {
            Set-RhEstado $chave "ok-wu:$($d.Versao)"
            Write-RhLog "  Mantido driver do fabricante via Windows Update: $($d.Versao)" 'Yellow'
        } else {
            $tudoOk = $false
            Write-RhLog '  Ainda sem o driver oficial; tento de novo no próximo login.' 'Yellow'
        }
    }
    # limpa os instaladores baixados (se faltou algo, guarda para o proximo login)
    if ($tudoOk) {
        foreach ($sub in @('intel', 'nvidia', 'amd')) {
            Remove-Item (Join-Path $RhCache $sub) -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    return $tudoOk
}
