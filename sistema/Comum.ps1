# =====================================================================
# RhWinOS - funcoes compartilhadas (carregado com ". Comum.ps1")
# Roda no Windows PowerShell 5.1 do proprio Windows.
# =====================================================================

$RhRaiz   = Join-Path $env:SystemDrive 'RhWinOS'
$RhLogs   = Join-Path $RhRaiz 'logs'
$RhCache  = Join-Path $RhRaiz 'cache'
$RhDados  = Join-Path $RhRaiz 'dados'
$RhEstado = 'HKLM:\SOFTWARE\RhWinOS'
$RhCfg    = Import-PowerShellDataFile -Path (Join-Path $RhRaiz 'Config.psd1')

foreach ($p in @($RhLogs, $RhCache)) {
    if (-not (Test-Path $p)) { New-Item -ItemType Directory -Path $p -Force | Out-Null }
}

try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072 -bor 12288 } catch {
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072 } catch {}
}

$script:RhArquivoLog = Join-Path $RhLogs 'RhWinOS.log'

function Set-RhLog([string]$Nome) {
    $script:RhArquivoLog = Join-Path $RhLogs $Nome
}

function Write-RhLog {
    param([string]$Mensagem, [string]$Cor = 'Gray')
    $linha = '{0}  {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Mensagem
    try { Write-Host $Mensagem -ForegroundColor $Cor } catch {}
    try { Add-Content -Path $script:RhArquivoLog -Value $linha -Encoding UTF8 } catch {}
}

function Test-RhAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-RhEstado([string]$Nome) {
    try { return (Get-ItemProperty -Path $RhEstado -Name $Nome -ErrorAction Stop).$Nome } catch { return $null }
}

function Set-RhEstado([string]$Nome, $Valor) {
    if (-not (Test-Path $RhEstado)) { New-Item -Path $RhEstado -Force | Out-Null }
    if ($Valor -is [int]) {
        Set-ItemProperty -Path $RhEstado -Name $Nome -Value $Valor -Type DWord
    } else {
        Set-ItemProperty -Path $RhEstado -Name $Nome -Value ([string]$Valor) -Type String
    }
}

# ---------------------------------------------------------------------
# Registro: aplica os itens do Config.psd1 (Raiz = HKLM ou HKCU)
# ---------------------------------------------------------------------
function Set-RhRegistro {
    param([ValidateSet('HKLM', 'HKCU')][string]$Raiz)
    foreach ($i in $RhCfg.Registro) {
        if ($i.Raiz -ne $Raiz) { continue }
        $chave = '{0}\{1}' -f $i.Raiz, $i.Chave
        switch ($i.Tipo) {
            'DWord'   { $null = & reg.exe add $chave /v $i.Nome /t REG_DWORD /d ([string]$i.Valor) /f 2>&1 }
            'String'  { $null = & reg.exe add $chave /v $i.Nome /t REG_SZ /d ([string]$i.Valor) /f 2>&1 }
            'Remover' { $null = & reg.exe delete $chave /v $i.Nome /f 2>&1 }
        }
    }
}

# ---------------------------------------------------------------------
# Servicos (item 5 e 6). Precisa rodar como SYSTEM ou administrador.
# ---------------------------------------------------------------------
function Set-RhInicioServico {
    param([string]$Nome, [int]$Start)
    $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$Nome"
    if (-not (Test-Path $k)) { return $false }
    $modo = switch ($Start) { 2 { 'auto' } 3 { 'demand' } 4 { 'disabled' } }
    $null = & sc.exe config $Nome start= $modo 2>&1
    try { Set-ItemProperty -Path $k -Name Start -Value $Start -Type DWord -ErrorAction Stop } catch {}
    return $true
}

function Set-RhServicos {
    foreach ($s in $RhCfg.ServicosDesativar) {
        $existe = Test-Path "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.Nome)"
        if (-not $existe) { continue }
        try { Stop-Service -Name $s.Nome -Force -ErrorAction Stop -WarningAction SilentlyContinue } catch {}
        $null = Set-RhInicioServico -Nome $s.Nome -Start 4
        if ($s.PorUsuario) {
            Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' -ErrorAction SilentlyContinue |
                Where-Object { $_.PSChildName -like "$($s.Nome)_*" } | ForEach-Object {
                    try { Stop-Service -Name $_.PSChildName -Force -ErrorAction Stop -WarningAction SilentlyContinue } catch {}
                    try { Set-ItemProperty -Path $_.PSPath -Name Start -Value 4 -Type DWord -ErrorAction Stop } catch {}
                }
        }
    }
    foreach ($s in $RhCfg.ServicosManual) {
        $null = Set-RhInicioServico -Nome $s.Nome -Start 3
    }
    Write-RhLog 'Serviços: lista aplicada (desativados + Edge Update em Manual).'
}

# ---------------------------------------------------------------------
# Energia (item 7): 90% maximo do processador (AC e DC) em todos os
# planos + Alto desempenho ativo.
# ---------------------------------------------------------------------
$RhGuidSubProc = '54533251-82be-4824-96c1-47b60b740d00'
$RhGuidMaxProc = 'bc5038f7-23e0-4960-96da-33abaf5935ec'
$RhGuidAlto    = '8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c'
$RhGuidMaximo  = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
$RhGuidAltoRh  = '5a1e7f00-4b2d-4c3e-9a10-52480000a001'   # copia propria se o Alto desempenho estiver oculto
$RhGuidMaxRh   = '5a1e7f00-4b2d-4c3e-9a10-52480000a002'   # copia propria do Desempenho maximo

function Get-RhPlanos {
    $saida = & powercfg.exe /list 2>&1
    $lista = @()
    foreach ($l in $saida) {
        if ("$l" -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') {
            $lista += $Matches[1].ToLower()
        }
    }
    return ,$lista
}

function Get-RhPlanoAlto {
    $lista = Get-RhPlanos
    if ($lista -contains $RhGuidAlto) { return $RhGuidAlto }
    if ($lista -contains $RhGuidAltoRh) { return $RhGuidAltoRh }
    return $null
}

function Set-RhEnergia {
    $lista = Get-RhPlanos
    if (($lista -notcontains $RhGuidAlto) -and ($lista -notcontains $RhGuidAltoRh)) {
        $null = & powercfg.exe -duplicatescheme $RhGuidAlto $RhGuidAltoRh 2>&1
    }
    if (($lista -notcontains $RhGuidMaximo) -and ($lista -notcontains $RhGuidMaxRh)) {
        $null = & powercfg.exe -duplicatescheme $RhGuidMaximo $RhGuidMaxRh 2>&1
    }
    $lista = Get-RhPlanos
    foreach ($g in $lista) {
        $null = & powercfg.exe /setacvalueindex $g $RhGuidSubProc $RhGuidMaxProc 90 2>&1
        $null = & powercfg.exe /setdcvalueindex $g $RhGuidSubProc $RhGuidMaxProc 90 2>&1
    }
    $alto = Get-RhPlanoAlto
    if ($alto) {
        $null = & powercfg.exe /setactive $alto 2>&1
        Set-RhEstado 'PlanoAltoDesempenho' $alto
        Write-RhLog ("Energia: máximo do processador 90% em {0} plano(s); Alto desempenho ativo." -f $lista.Count)
    } else {
        $ativo = (& powercfg.exe /getactivescheme 2>&1) -join ' '
        if ($ativo -match '([0-9a-fA-F-]{36})') { $null = & powercfg.exe /setactive $Matches[1] 2>&1 }
        Write-RhLog 'Energia: 90% aplicado, mas o plano Alto desempenho não pôde ser criado neste PC.' 'Yellow'
    }
}

# ---------------------------------------------------------------------
# Item 3: nada de ASUS nem Acer (apps, servicos, tarefas, drivers)
# ---------------------------------------------------------------------
function Add-RhBloqueioDispositivo([string[]]$Ids) {
    if (-not $Ids -or $Ids.Count -eq 0) { return }
    $base  = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeviceInstall\Restrictions'
    $lista = "$base\DenyDeviceIDs"
    if (-not (Test-Path $lista)) { New-Item -Path $lista -Force | Out-Null }
    Set-ItemProperty -Path $base -Name 'DenyDeviceIDs' -Value 1 -Type DWord
    Set-ItemProperty -Path $base -Name 'DenyDeviceIDsRetroactive' -Value 0 -Type DWord
    $props = (Get-ItemProperty -Path $lista).PSObject.Properties | Where-Object { $_.Name -match '^\d+$' }
    $atuais = @($props | ForEach-Object { [string]$_.Value })
    $n = 0
    foreach ($p in $props) { if ([int]$p.Name -gt $n) { $n = [int]$p.Name } }
    foreach ($id in $Ids) {
        if ([string]::IsNullOrWhiteSpace($id)) { continue }
        if ($atuais -contains $id) { continue }
        $n++
        Set-ItemProperty -Path $lista -Name "$n" -Value $id -Type String
        $atuais += $id
        Write-RhLog "Bloqueado para não voltar pelo Windows Update: $id"
    }
}

function Invoke-RhComTempo {
    param([string]$Arquivo, [string]$Argumentos, [int]$Minutos = 10)
    try {
        $p = Start-Process -FilePath $Arquivo -ArgumentList $Argumentos -PassThru -WindowStyle Hidden -ErrorAction Stop
        if (-not $p.WaitForExit($Minutos * 60000)) {
            try { $p.Kill() } catch {}
            return -999
        }
        return $p.ExitCode
    } catch {
        return -998
    }
}

function Get-RhProgramasProibidos {
    $padrao = $RhCfg.FabricantesProibidos
    $chaves = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    Get-ItemProperty -Path $chaves -ErrorAction SilentlyContinue | Where-Object {
        $_.DisplayName -and (("$($_.Publisher)" -match $padrao) -or ("$($_.DisplayName)" -match $padrao))
    }
}

function Remove-RhAsusAcer {
    $padrao = $RhCfg.FabricantesProibidos
    $achou = 0

    # 1) Apps da Loja (Armoury Crate, MyASUS, Acer Care Center...)
    try {
        Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object {
            ($_.Name -match $padrao) -or ($_.Publisher -match $padrao) -or ($_.Name -like 'B9ECED6F.*') -or ($_.Name -like 'AcerIncorporated.*')
        } | ForEach-Object {
            $achou++
            Write-RhLog "Removendo app: $($_.Name)" 'Yellow'
            try { Remove-AppxPackage -Package $_.PackageFullName -AllUsers -ErrorAction Stop } catch {
                try { Remove-AppxPackage -Package $_.PackageFullName -ErrorAction Stop } catch {}
            }
        }
        Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object {
            ($_.DisplayName -match $padrao) -or ($_.DisplayName -like 'B9ECED6F.*') -or ($_.DisplayName -like 'AcerIncorporated.*')
        } | ForEach-Object {
            $achou++
            try { Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName -ErrorAction Stop | Out-Null } catch {}
        }
    } catch {}

    # 2) Servicos
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object {
        ($_.Name -match $padrao) -or ($_.DisplayName -match $padrao) -or ("$($_.PathName)" -match '(?i)\\(asus|asustek|acer|armoury[^\\]*)\\')
    } | ForEach-Object {
        $achou++
        Write-RhLog "Removendo serviço: $($_.Name) ($($_.DisplayName))" 'Yellow'
        try { Stop-Service -Name $_.Name -Force -ErrorAction Stop } catch {}
        $null = & sc.exe config $_.Name start= disabled 2>&1
        $null = & sc.exe delete $_.Name 2>&1
    }

    # 3) Programas instalados
    foreach ($prog in @(Get-RhProgramasProibidos)) {
        $achou++
        Write-RhLog "Desinstalando: $($prog.DisplayName)" 'Yellow'
        $cmd = "$($prog.QuietUninstallString)"
        if (-not $cmd) { $cmd = "$($prog.UninstallString)" }
        if ($cmd -match '(?i)msiexec' -and $cmd -match '(\{[0-9A-Fa-f-]{36}\})') {
            $null = Invoke-RhComTempo -Arquivo 'msiexec.exe' -Argumentos "/x $($Matches[1]) /qn /norestart" -Minutos 10
        } elseif ($prog.QuietUninstallString) {
            $null = Invoke-RhComTempo -Arquivo 'cmd.exe' -Argumentos "/c `"$cmd`"" -Minutos 10
        } elseif ($cmd) {
            # tenta os modos silenciosos mais comuns (NSIS / Inno Setup / InstallShield)
            $exe = $cmd; $resto = ''
            if ($cmd -match '^"([^"]+)"\s*(.*)$') { $exe = $Matches[1]; $resto = $Matches[2] }
            elseif ($cmd -match '^(\S+\.exe)\s*(.*)$') { $exe = $Matches[1]; $resto = $Matches[2] }
            if (Test-Path $exe) {
                $null = Invoke-RhComTempo -Arquivo $exe -Argumentos "$resto /S /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /quiet" -Minutos 10
            }
        }
    }

    # 4) Tarefas agendadas
    try {
        Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object {
            ($_.TaskPath -match $padrao) -or ($_.TaskName -match $padrao)
        } | ForEach-Object {
            $achou++
            try { Unregister-ScheduledTask -TaskName $_.TaskName -TaskPath $_.TaskPath -Confirm:$false -ErrorAction Stop } catch {}
        }
    } catch {}

    # 5) Pacotes de driver ASUS/Acer (componentes de software, extensoes e sistema)
    try {
        $dispositivos = @(Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue)
        $pacotes = @(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object {
            ("$($_.ProviderName)" -match $padrao) -and ($_.ClassName -in @('SoftwareComponent', 'Extension', 'System'))
        })
        foreach ($pk in $pacotes) {
            $achou++
            $inf = Split-Path -Leaf $pk.Driver
            if ($pk.ClassName -in @('SoftwareComponent', 'System')) {
                $ids = @($dispositivos | Where-Object { $_.InfName -eq $inf -and $_.HardWareID } | ForEach-Object { [string]$_.HardWareID })
                Add-RhBloqueioDispositivo -Ids $ids
            }
            Write-RhLog "Removendo driver $inf ($($pk.ProviderName), $($pk.ClassName))" 'Yellow'
            $null = & pnputil.exe /delete-driver $inf /uninstall /force 2>&1
        }
    } catch {
        Write-RhLog "Aviso: não foi possível listar drivers: $($_.Exception.Message)" 'Yellow'
    }

    if ($achou -eq 0) { Write-RhLog 'ASUS/Acer: nada encontrado (ok).' }
    return $achou
}

# ---------------------------------------------------------------------
# Garante que a conta do jogador continua administradora
# ---------------------------------------------------------------------
function Set-RhContaAdmin {
    try {
        $admins = @(Get-LocalGroupMember -SID 'S-1-5-32-544' -ErrorAction Stop | ForEach-Object { ($_.Name -split '\\')[-1] })
        $u = Get-LocalUser -Name 'Jogador' -ErrorAction Stop
        if ($admins -notcontains $u.Name) {
            Add-LocalGroupMember -SID 'S-1-5-32-544' -Member $u.Name -ErrorAction Stop
            Write-RhLog 'Conta Jogador adicionada ao grupo Administradores.'
        }
    } catch {}
}
