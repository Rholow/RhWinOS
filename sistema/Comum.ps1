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
            'Binary'  { $null = & reg.exe add $chave /v $i.Nome /t REG_BINARY /d ([string]$i.Valor) /f 2>&1 }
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

# =====================================================================
# Kit AllyOS (Prompt 2) - funcoes compartilhadas
# =====================================================================
$RhUA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36'
$Rh7z = Join-Path $RhRaiz 'bin\7z.exe'
$RhEstadoUsuario = 'HKCU:\Software\RhWinOS'

function Get-RhEstadoUsuario([string]$Nome) {
    try { return (Get-ItemProperty -Path $RhEstadoUsuario -Name $Nome -ErrorAction Stop).$Nome } catch { return $null }
}

function Set-RhEstadoUsuario([string]$Nome, $Valor) {
    if (-not (Test-Path $RhEstadoUsuario)) { New-Item -Path $RhEstadoUsuario -Force | Out-Null }
    if ($Valor -is [int]) { Set-ItemProperty -Path $RhEstadoUsuario -Name $Nome -Value $Valor -Type DWord }
    else { Set-ItemProperty -Path $RhEstadoUsuario -Name $Nome -Value ([string]$Valor) -Type String }
}

# ---------------------------------------------------------------------
# Placas de video (PCI, classe Display)
# ---------------------------------------------------------------------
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

function Test-RhTemPlaca([string]$Fabricante) {
    $g = Get-RhGPUs
    return (@($g | Where-Object { $_.Fabricante -eq $Fabricante }).Count -gt 0)
}

# Intel Arc (Alchemist, Battlemage, Arc integrada do Meteor/Lunar/Arrow Lake)
function Test-RhIntelArc {
    $g = Get-RhGPUs
    return (@($g | Where-Object { $_.Fabricante -eq 'Intel' -and ($_.Dev -match '^(56|7D|E2|64)' -or $_.Nome -match '(?i)\barc\b') }).Count -gt 0)
}

# Duas placas (integrada + dedicada): so assim faz sentido escolher a placa por jogo
function Test-RhDuasPlacas {
    $g = Get-RhGPUs
    return (@($g | ForEach-Object { $_.Instancia } | Select-Object -Unique).Count -ge 2)
}

# ---------------------------------------------------------------------
# Tela na maior taxa de atualizacao (tela principal, resolucao atual).
# Precisa rodar na sessao do usuario. Devolve a taxa final (Hz).
# ---------------------------------------------------------------------
function Initialize-RhTela {
    if ('RhTela' -as [type]) { return }
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class RhTela {
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    public struct DEVMODE {
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmDeviceName;
        public short dmSpecVersion; public short dmDriverVersion; public short dmSize; public short dmDriverExtra;
        public int dmFields; public int dmPositionX; public int dmPositionY; public int dmDisplayOrientation; public int dmDisplayFixedOutput;
        public short dmColor; public short dmDuplex; public short dmYResolution; public short dmTTOption; public short dmCollate;
        [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string dmFormName;
        public short dmLogPixels; public int dmBitsPerPel; public int dmPelsWidth; public int dmPelsHeight;
        public int dmDisplayFlags; public int dmDisplayFrequency;
        public int dmICMMethod; public int dmICMIntent; public int dmMediaType; public int dmDitherType;
        public int dmReserved1; public int dmReserved2; public int dmPanningWidth; public int dmPanningHeight;
    }
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern bool EnumDisplaySettingsW(string dev, int mode, ref DEVMODE dm);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int ChangeDisplaySettingsExW(string dev, ref DEVMODE dm, IntPtr hwnd, int flags, IntPtr param);
    public static bool Modo(int i, out DEVMODE d) {
        d = new DEVMODE(); d.dmSize = (short)Marshal.SizeOf(typeof(DEVMODE));
        return EnumDisplaySettingsW(null, i, ref d);
    }
    // CDS_UPDATEREGISTRY = 1 ; DM_DISPLAYFREQUENCY = 0x400000
    public static int Taxa(int hz) {
        DEVMODE d; if (!Modo(-1, out d)) return -99;
        d.dmDisplayFrequency = hz; d.dmFields = 0x400000;
        return ChangeDisplaySettingsExW(null, ref d, IntPtr.Zero, 1, IntPtr.Zero);
    }
}
'@
}

function Get-RhTaxaTela {
    # devolve @{ Atual; Maxima }
    try {
        Initialize-RhTela
        $cur = New-Object RhTela+DEVMODE
        if (-not [RhTela]::Modo(-1, [ref]$cur) -or $cur.dmPelsWidth -eq 0) { return @{ Atual = 0; Maxima = 0 } }
        $max = $cur.dmDisplayFrequency
        $m = New-Object RhTela+DEVMODE
        for ($i = 0; $i -lt 5000; $i++) {
            if (-not [RhTela]::Modo($i, [ref]$m)) { break }
            if ($m.dmPelsWidth -eq $cur.dmPelsWidth -and $m.dmPelsHeight -eq $cur.dmPelsHeight -and
                $m.dmBitsPerPel -eq $cur.dmBitsPerPel -and $m.dmDisplayFrequency -gt $max) { $max = $m.dmDisplayFrequency }
        }
        return @{ Atual = [int]$cur.dmDisplayFrequency; Maxima = [int]$max }
    } catch { return @{ Atual = 0; Maxima = 0 } }
}

function Set-RhTaxaMaxima {
    $t = Get-RhTaxaTela
    if ($t.Maxima -gt $t.Atual -and $t.Atual -gt 0) {
        $r = [RhTela]::Taxa($t.Maxima)
        if ($r -eq 0) { Write-RhLog ("Tela: {0} Hz -> {1} Hz" -f $t.Atual, $t.Maxima) 'Green'; return $t.Maxima }
        Write-RhLog ("Tela: não consegui passar para {0} Hz (código {1})" -f $t.Maxima, $r) 'Yellow'
        return $t.Atual
    }
    return $t.Atual
}

# ---------------------------------------------------------------------
# Pastas de jogos (Steam com bibliotecas extras, Xbox, Epic, GOG, EA, Ubisoft)
# ---------------------------------------------------------------------
function Get-RhPastaSteam {
    $s = $null
    try { $s = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -Name SteamPath -ErrorAction Stop).SteamPath } catch {}
    if (-not $s) { try { $s = (Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' -Name InstallPath -ErrorAction Stop).InstallPath } catch {} }
    if (-not $s) { $s = Join-Path ${env:ProgramFiles(x86)} 'Steam' }
    return ($s -replace '/', '\')
}

# Lista sem repetidos, sem diferenciar maiusculas (a Steam grava o caminho em minusculas no registro)
function Get-RhUnicos([string[]]$Itens) {
    $vistos = @{}
    $saida = New-Object Collections.Generic.List[string]
    foreach ($i in $Itens) {
        if (-not $i) { continue }
        $k = $i.TrimEnd('\').ToLower()
        if ($vistos.ContainsKey($k)) { continue }
        $vistos[$k] = $true
        $saida.Add($i.TrimEnd('\'))
    }
    return $saida.ToArray()
}

# Bibliotecas da Steam (pasta da Steam + as do libraryfolders.vdf)
function Get-RhBibliotecasSteam {
    $steam = Get-RhPastaSteam
    $libs = New-Object Collections.Generic.List[string]
    $libs.Add($steam)
    $vdf = $null
    try { $vdf = Get-Content ([IO.Path]::Combine($steam, 'steamapps\libraryfolders.vdf')) -Raw -ErrorAction Stop } catch {}
    if ($vdf) {
        foreach ($m in [regex]::Matches($vdf, '"path"\s+"([^"]+)"')) { $libs.Add(($m.Groups[1].Value -replace '\\\\', '\').TrimEnd('\')) }
    }
    return (Get-RhUnicos $libs.ToArray())
}

function Get-RhPastasJogos([switch]$SoExistentes) {
    $lista = New-Object Collections.Generic.List[string]
    foreach ($b in (Get-RhBibliotecasSteam)) { $lista.Add(([IO.Path]::Combine($b, 'steamapps\common'))) }
    $letras = @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Root -match '^[A-Z]:\\$' } | ForEach-Object { $_.Root.Substring(0, 1) })
    foreach ($p in $RhCfg.PastasJogos) {
        $e = [Environment]::ExpandEnvironmentVariables($p)
        if ($e.StartsWith('?:')) { foreach ($l in $letras) { $lista.Add($l + $e.Substring(1)) } }
        else { $lista.Add($e) }
    }
    $saida = @(Get-RhUnicos $lista.ToArray())
    if ($SoExistentes) { $saida = @($saida | Where-Object { Test-Path -LiteralPath $_ }) }
    return $saida
}

# Jogo aberto agora? (qualquer processo rodando de dentro de uma pasta de jogos)
function Test-RhJogoAberto {
    $pastas = @(Get-RhPastasJogos -SoExistentes | ForEach-Object { $_.TrimEnd('\').ToLower() + '\' })
    if ($pastas.Count -eq 0) { return $false }
    foreach ($p in @(Get-Process -ErrorAction SilentlyContinue)) {
        $c = $null
        try { $c = $p.Path } catch {}
        if (-not $c) { continue }
        $c = $c.ToLower()
        foreach ($d in $pastas) { if ($c.StartsWith($d)) { return $true } }
    }
    return $false
}

# Na tomada? (desktop sem bateria = sempre na tomada)
function Test-RhNaTomada {
    try {
        $b = @(Get-CimInstance -Namespace 'root/wmi' -ClassName BatteryStatus -ErrorAction Stop)
        if ($b.Count -eq 0) { return $true }
        return (@($b | Where-Object { $_.PowerOnline }).Count -gt 0)
    } catch {
        try {
            $w = @(Get-CimInstance Win32_Battery -ErrorAction Stop)
            if ($w.Count -eq 0) { return $true }
            return (@($w | Where-Object { $_.BatteryStatus -eq 2 }).Count -gt 0)
        } catch { return $true }
    }
}

# ---------------------------------------------------------------------
# Jogos na placa dedicada (so quando ha duas placas): todo .exe das pastas
# de jogos fica em "Alto desempenho". Nunca troca uma escolha que ja exista.
# ---------------------------------------------------------------------
function Set-RhJogosNaDedicada {
    if (-not (Test-RhDuasPlacas)) { return 0 }
    $key = 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
    if (-not (Test-Path $key)) { New-Item -Path $key -Force | Out-Null }
    $tem = @{}
    foreach ($n in (Get-Item -LiteralPath $key).GetValueNames()) { $tem[$n.ToLower()] = $true }
    $pular = '(?i)^(unins|vc_?redist|dxsetup|dotnet|ue4prereq|uninstall|crashreport|unitycrashhandler|crashpad|setup|install|easyanticheat_setup|be_?service|steamerrorreporter)'
    $extras = @()
    foreach ($nome in @('SCSKiller', 'HelixSR')) {
        foreach ($raiz in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, (Join-Path $env:LOCALAPPDATA 'Programs'))) {
            if (-not $raiz) { continue }
            $p = Join-Path $raiz $nome
            if (Test-Path $p) { $extras += @(Get-ChildItem -LiteralPath $p -Filter '*.exe' -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '(?i)^unins' }) }
        }
    }
    $n = 0
    $arquivos = @($extras)
    foreach ($d in (Get-RhPastasJogos -SoExistentes)) {
        $arquivos += @(Get-ChildItem -LiteralPath $d -Recurse -Filter '*.exe' -File -ErrorAction SilentlyContinue)
    }
    foreach ($f in $arquivos) {
        if ($f.Name -match $pular -or $f.FullName -match '(?i)\\_?CommonRedist\\|\\Redist\\' -or $tem.ContainsKey($f.FullName.ToLower())) { continue }
        New-ItemProperty -LiteralPath $key -Name $f.FullName -Value 'GpuPreference=2;' -PropertyType String -Force -ErrorAction SilentlyContinue | Out-Null
        $tem[$f.FullName.ToLower()] = $true
        $n++
    }
    if ($n -gt 0) { Write-RhLog "Placa dedicada: $n jogo(s)/app(s) novos em Alto desempenho." }
    return $n
}

# Tira a marca "Desabilitar otimizacoes de tela cheia" que alguns jogos/instaladores gravam
function Clear-RhFsoOptOut {
    $n = 0
    foreach ($lk in 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers',
                    'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers') {
        $item = Get-Item -LiteralPath $lk -ErrorAction SilentlyContinue
        if (-not $item) { continue }
        foreach ($exe in $item.GetValueNames()) {
            $v = [string]$item.GetValue($exe)
            if ($v -notmatch 'DISABLEDXMAXIMIZEDWINDOWEDMODE') { continue }
            $nv = (($v -split '\s+') | Where-Object { $_ -and $_ -ne 'DISABLEDXMAXIMIZEDWINDOWEDMODE' }) -join ' '
            if ($nv -eq '~' -or -not $nv) { Remove-ItemProperty -LiteralPath $lk -Name $exe -ErrorAction SilentlyContinue }
            else { Set-ItemProperty -LiteralPath $lk -Name $exe -Value $nv -ErrorAction SilentlyContinue }
            $n++
        }
    }
    return $n
}

# ---------------------------------------------------------------------
# Defender: nao escaneia as pastas de jogos e usa no maximo ~20% da CPU
# (o Defender continua ligado com protecao em tempo real)
# ---------------------------------------------------------------------
# Pastas que o Defender nao escaneia (como no Optimize do kit):
#   steamapps inteiro de cada biblioteca, XboxGames, demais lojas, e os caches de shader
#   (D3DSCache, NVIDIA DXCache/GLCache, AMD DxCache/VkCache) e o SCSKiller de cada usuario
function Get-RhExclusoesDefender {
    $lista = New-Object Collections.Generic.List[string]
    foreach ($b in (Get-RhBibliotecasSteam)) { $lista.Add(([IO.Path]::Combine($b, 'steamapps'))) }
    foreach ($p in (Get-RhPastasJogos -SoExistentes)) { if ($p -notmatch '(?i)\\steamapps\\common$') { $lista.Add($p) } }
    $nv = Test-RhTemPlaca 'NVIDIA'
    $amd = Test-RhTemPlaca 'AMD'
    $locais = New-Object Collections.Generic.List[string]
    foreach ($u in @(Get-ChildItem (Join-Path $env:SystemDrive 'Users') -Directory -Force -ErrorAction SilentlyContinue)) {
        if ($u.Name -in @('Public', 'Default', 'Default User', 'All Users')) { continue }
        $la = Join-Path $u.FullName 'AppData\Local'
        if (Test-Path -LiteralPath $la) { $locais.Add($la) }
    }
    if ($env:LOCALAPPDATA -and $env:LOCALAPPDATA -notmatch '(?i)systemprofile') { $locais.Add($env:LOCALAPPDATA) }
    foreach ($la in (Get-RhUnicos $locais.ToArray())) {
        $lista.Add(([IO.Path]::Combine($la, 'D3DSCache')))
        $lista.Add(([IO.Path]::Combine($la, 'SCSKiller')))
        if ($nv) { $lista.Add(([IO.Path]::Combine($la, 'NVIDIA\DXCache'))); $lista.Add(([IO.Path]::Combine($la, 'NVIDIA\GLCache'))) }
        if ($amd) { $lista.Add(([IO.Path]::Combine($la, 'AMD\DxCache'))); $lista.Add(([IO.Path]::Combine($la, 'AMD\VkCache'))) }
    }
    return (Get-RhUnicos $lista.ToArray())
}

function Set-RhDefenderJogos {
    try { Set-MpPreference -ScanAvgCPULoadFactor 20 -EnableLowCpuPriority $true -ErrorAction Stop } catch {
        Write-RhLog "Defender: limite de CPU não aplicado ($($_.Exception.Message))" 'Yellow'
    }
    $atuais = @{}
    try { foreach ($x in @((Get-MpPreference -ErrorAction Stop).ExclusionPath)) { if ($x) { $atuais[$x.TrimEnd('\').ToLower()] = $true } } } catch {}
    $novas = 0
    foreach ($p in (Get-RhExclusoesDefender)) {
        if ($atuais.ContainsKey($p.TrimEnd('\').ToLower())) { continue }
        try { Add-MpPreference -ExclusionPath $p -ErrorAction Stop; $novas++ } catch {}
    }
    if ($novas -gt 0) { Write-RhLog "Defender: $novas pasta(s) de jogos/caches sem escaneamento (Defender continua ligado)." }
}

# OneDrive desinstalado (como no Optimize do kit). Roda na sessao do usuario.
# Devolve $true (desinstalou ou nao tinha) ou $false (so da para tirar como administrador).
function Remove-RhOneDrive {
    $porUsuario = Join-Path $env:LOCALAPPDATA 'Microsoft\OneDrive\OneDrive.exe'
    $maquina = @((Join-Path $env:ProgramFiles 'Microsoft OneDrive\OneDrive.exe'),
                 (Join-Path ${env:ProgramFiles(x86)} 'Microsoft OneDrive\OneDrive.exe')) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }
    $temUsuario = Test-Path -LiteralPath $porUsuario
    $temMaquina = @($maquina).Count -gt 0
    if (-not $temUsuario -and -not $temMaquina) { return $true }
    if ($temMaquina -and -not $temUsuario -and -not (Test-RhAdmin)) { return $false }
    Get-Process -Name OneDrive -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    $setups = @((Join-Path $env:SystemRoot 'System32\OneDriveSetup.exe'), (Join-Path $env:SystemRoot 'SysWOW64\OneDriveSetup.exe'))
    $setups += @(Get-ChildItem -Path (Join-Path $env:LOCALAPPDATA 'Microsoft\OneDrive\*\OneDriveSetup.exe'), (Join-Path $env:ProgramFiles 'Microsoft OneDrive\*\OneDriveSetup.exe') -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    $s = @($setups | Where-Object { $_ -and (Test-Path -LiteralPath $_) }) | Select-Object -First 1
    if (-not $s) { return $true }
    $arg = '/uninstall'
    if ($temMaquina -and (Test-RhAdmin)) { $arg = '/uninstall /allusers' }
    $c = Invoke-RhComTempo -Arquivo $s -Argumentos $arg -Minutos 10
    Write-RhLog "OneDrive: desinstalado (código $c)."
    return $true
}

# ---------------------------------------------------------------------
# Pacote Killer fora (servicos, Control Center). O driver do Wi-Fi/cabo fica.
# ---------------------------------------------------------------------
function Remove-RhKiller {
    $n = 0
    foreach ($nome in $RhCfg.KillerServicos) {
        $s = Get-Service -Name $nome -ErrorAction SilentlyContinue
        if (-not $s) { $s = Get-Service -DisplayName $nome -ErrorAction SilentlyContinue }
        if (-not $s -or $s.StartType -eq 'Disabled') { continue }
        try { Stop-Service -Name $s.Name -Force -ErrorAction Stop } catch {}
        $null = & sc.exe config $s.Name start= disabled 2>&1
        Write-RhLog "Killer: serviço $($s.Name) desativado." 'Yellow'
        $n++
    }
    try {
        Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)^RivetNetworks\.|KillerControlCenter|KillerIntelligenceCenter' } | ForEach-Object {
            $n++
            Write-RhLog "Killer: removendo app $($_.Name)" 'Yellow'
            try { Remove-AppxPackage -Package $_.PackageFullName -AllUsers -ErrorAction Stop } catch {}
        }
        Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -match '(?i)^RivetNetworks\.|KillerControlCenter' } | ForEach-Object {
            try { Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName -ErrorAction Stop | Out-Null } catch {}
        }
    } catch {}
    try {
        # so os componentes de software do pacote Killer (NUNCA o driver de rede: classe Net fica)
        Get-WindowsDriver -Online -ErrorAction Stop | Where-Object {
            $_.ClassName -eq 'SoftwareComponent' -and (("$($_.ProviderName)" -match '(?i)rivet|killer') -or ("$($_.OriginalFileName)" -match '(?i)\\killer[^\\]*\.inf$'))
        } | ForEach-Object {
            $n++
            $inf = Split-Path -Leaf $_.Driver
            Write-RhLog "Killer: removendo $inf ($($_.ClassName))" 'Yellow'
            $null = & pnputil.exe /delete-driver $inf /uninstall /force 2>&1
        }
    } catch {}
    return $n
}

# ---------------------------------------------------------------------
# Atalhos (.lnk)
# ---------------------------------------------------------------------
$RhPS = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

function New-RhAtalho {
    param([string]$Arquivo, [string]$Alvo, [string]$Argumentos = '', [string]$Icone = '', [string]$Descricao = '')
    try {
        $sh = New-Object -ComObject WScript.Shell
        $a = $sh.CreateShortcut($Arquivo)
        $a.TargetPath = $Alvo
        if ($Argumentos) { $a.Arguments = $Argumentos }
        $a.WorkingDirectory = $RhRaiz
        if ($Icone) { $a.IconLocation = $Icone }
        if ($Descricao) { $a.Description = $Descricao }
        $a.Save()
        return $true
    } catch { return $false }
}

function New-RhAtalhoScript([string]$Arquivo, [string]$Script, [string]$Parametros = '', [string]$Icone = '', [string]$Descricao = '') {
    $arg = "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $RhRaiz $Script)`""
    if ($Parametros) { $arg += " $Parametros" }
    return (New-RhAtalho -Arquivo $Arquivo -Alvo $RhPS -Argumentos $arg -Icone $Icone -Descricao $Descricao)
}

# Reabre o proprio script como administrador (atalhos clicados pelo usuario)
function Assert-RhElevado([string]$Script, [string]$Parametros = '') {
    if (Test-RhAdmin) { return }
    try {
        $arg = "-NoProfile -ExecutionPolicy Bypass -File `"$Script`""
        if ($Parametros) { $arg += " $Parametros" }
        Start-Process -FilePath $RhPS -Verb RunAs -ArgumentList $arg
    } catch {}
    exit
}

function Show-RhAviso([string]$Texto, [string]$Titulo = 'RhWinOS', [int]$Icone = 64) {
    try {
        $sh = New-Object -ComObject WScript.Shell
        return $sh.Popup($Texto, 0, $Titulo, $Icone)
    } catch { return $null }
}

# ---------------------------------------------------------------------
# winget
# ---------------------------------------------------------------------
function Get-RhWinget([int]$Tentativas = 40) {
    for ($i = 0; $i -lt $Tentativas; $i++) {
        $c = Get-Command winget.exe -ErrorAction SilentlyContinue
        if ($c) { return $c.Source }
        $p = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
        if (Test-Path $p) { return $p }
        $sys = @(Resolve-Path (Join-Path $env:ProgramFiles 'WindowsApps\Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe\winget.exe') -ErrorAction SilentlyContinue | Sort-Object Path -Descending)
        if ($sys.Count -gt 0) { return $sys[0].Path }
        if ($i -eq 0 -or $i -eq 10) {
            try { Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ErrorAction Stop } catch {}
        }
        Start-Sleep -Seconds 15
    }
    return $null
}

# codigos da winget que contam como "ok": 0, sem atualizacao aplicavel (0x8A15002B), ja instalado (0x8A150061)
$RhWingetOk = @(0, -1978335189, -1978335135)

# ---------------------------------------------------------------------
# GitHub (ultimo release) e instalador sem janela
# ---------------------------------------------------------------------
function Get-RhReleaseGitHub([string]$Repo) {
    for ($i = 1; $i -le 3; $i++) {
        try {
            return Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/releases/latest" -UseBasicParsing -Headers @{ 'User-Agent' = 'RhWinOS'; 'Accept' = 'application/vnd.github+json' } -TimeoutSec 60 -ErrorAction Stop
        } catch {
            if ($i -lt 3) { Start-Sleep -Seconds (10 * $i) } else { Write-RhLog "GitHub ($Repo): $($_.Exception.Message)" 'Yellow' }
        }
    }
    return $null
}

function Get-RhArquivoWeb {
    # baixa com curl (continua de onde parou, 5 tentativas); confere SHA256 se vier
    param([string]$Url, [string]$Destino, [string]$Sha256 = '', [string]$Referer = '')
    $pasta = Split-Path -Parent $Destino
    if (-not (Test-Path $pasta)) { New-Item -ItemType Directory -Path $pasta -Force | Out-Null }
    if (Test-Path $Destino) { Remove-Item $Destino -Force -ErrorAction SilentlyContinue }
    $parcial = "$Destino.part"
    $base = @('-L', '--fail', '--retry', '5', '--retry-delay', '10', '--connect-timeout', '30', '-s', '-S', '-A', $RhUA, '-o', $parcial)
    if ($Referer) { $base += @('-e', $Referer) }
    Write-RhLog "Baixando: $Url"
    & curl.exe @base -C - $Url 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Remove-Item $parcial -Force -ErrorAction SilentlyContinue
        & curl.exe @base $Url 2>&1 | Out-Null
    }
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $parcial)) { Write-RhLog "Falha no download (curl $LASTEXITCODE)." 'Red'; return $false }
    Move-Item -Path $parcial -Destination $Destino -Force
    if ($Sha256) {
        $h = (Get-FileHash -Path $Destino -Algorithm SHA256).Hash
        if ($h -ne $Sha256.ToUpper()) {
            Write-RhLog "Arquivo corrompido (SHA256 $h, esperado $Sha256). Apagando." 'Red'
            Remove-Item $Destino -Force -ErrorAction SilentlyContinue
            return $false
        }
    }
    return $true
}

# Descobre o tipo do instalador pelos bytes do arquivo
function Get-RhTipoInstalador([string]$Arquivo) {
    $ext = [IO.Path]::GetExtension($Arquivo).ToLower()
    if ($ext -eq '.msi') { return 'msi' }
    if ($ext -eq '.zip') { return 'zip' }
    try {
        $fs = [IO.File]::OpenRead($Arquivo)
        try {
            $tam = [int][Math]::Min($fs.Length, 16MB)
            $buf = New-Object byte[] $tam
            $null = $fs.Read($buf, 0, $tam)
        } finally { $fs.Close() }
        $txt = [Text.Encoding]::ASCII.GetString($buf)
        $uni = [Text.Encoding]::Unicode.GetString($buf)
        if ($txt.Contains('Inno Setup') -or $uni.Contains('Inno Setup')) { return 'inno' }
        if ($txt.Contains('NullsoftInst') -or $txt.Contains('Nullsoft.NSIS')) { return 'nsis' }
        if ($txt.Contains('Squirrel') -or $uni.Contains('Squirrel')) { return 'squirrel' }
        if ($txt.Contains('WixBundle') -or $txt.Contains('WixStdBA')) { return 'burn' }
    } catch {}
    return 'portatil'
}

# Instala sem janela. Devolve $true se deu certo.
function Install-RhPacoteBaixado {
    param([string]$Arquivo, [string]$Nome, [string]$ArgsInno = '')
    $tipo = Get-RhTipoInstalador $Arquivo
    Write-RhLog "$Nome : instalador tipo '$tipo'."
    $c = -1
    switch ($tipo) {
        'msi'      { $c = Invoke-RhComTempo -Arquivo 'msiexec.exe' -Argumentos "/i `"$Arquivo`" /qn /norestart" -Minutos 20 }
        'inno'     { $a = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-'; if ($ArgsInno) { $a += " $ArgsInno" }
                     $c = Invoke-RhComTempo -Arquivo $Arquivo -Argumentos $a -Minutos 20 }
        'nsis'     { $c = Invoke-RhComTempo -Arquivo $Arquivo -Argumentos '/S' -Minutos 20 }
        'squirrel' { $c = Invoke-RhComTempo -Arquivo $Arquivo -Argumentos '--silent' -Minutos 20 }
        'burn'     { $c = Invoke-RhComTempo -Arquivo $Arquivo -Argumentos '/quiet /norestart' -Minutos 20 }
        'zip'      {
            $dest = Join-Path $env:ProgramFiles $Nome
            New-Item -ItemType Directory -Path $dest -Force | Out-Null
            $null = & $Rh7z x -y "-o$dest" $Arquivo 2>&1
            $c = $LASTEXITCODE
            # zip com uma pasta so dentro: sobe o conteudo um nivel
            $filhos = @(Get-ChildItem -LiteralPath $dest -Force)
            if ($c -eq 0 -and $filhos.Count -eq 1 -and $filhos[0].PSIsContainer) {
                Get-ChildItem -LiteralPath $filhos[0].FullName -Force | Move-Item -Destination $dest -Force -ErrorAction SilentlyContinue
                Remove-Item -LiteralPath $filhos[0].FullName -Recurse -Force -ErrorAction SilentlyContinue
            }
            if ($c -eq 0) { $null = New-RhAtalhoApp -Nome $Nome -Pasta $dest }
        }
        default    {
            # .exe portatil: vai para Arquivos de Programas com atalho no Iniciar
            $dest = Join-Path $env:ProgramFiles $Nome
            New-Item -ItemType Directory -Path $dest -Force | Out-Null
            Copy-Item -LiteralPath $Arquivo -Destination (Join-Path $dest (Split-Path -Leaf $Arquivo)) -Force
            $c = 0
            $null = New-RhAtalhoApp -Nome $Nome -Pasta $dest
        }
    }
    Write-RhLog "$Nome : código $c"
    return ($c -eq 0 -or $c -eq 3010)
}

# Atalho no menu Iniciar (todos os usuarios) para app portatil
function New-RhAtalhoApp([string]$Nome, [string]$Pasta) {
    $exe = @(Get-ChildItem -LiteralPath $Pasta -Filter '*.exe' -File -Recurse -ErrorAction SilentlyContinue |
             Where-Object { $_.Name -notmatch '(?i)unins|setup|update|crash|helper' } |
             Sort-Object @{ e = { if ($_.BaseName -match [regex]::Escape($Nome)) { 0 } else { 1 } } }, @{ e = { $_.FullName.Length } } |
             Select-Object -First 1)
    if ($exe.Count -eq 0) { return $false }
    $menu = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs'
    return (New-RhAtalho -Arquivo (Join-Path $menu "$Nome.lnk") -Alvo $exe[0].FullName -Icone "$($exe[0].FullName),0")
}

# ---------------------------------------------------------------------
# Pontos de restauracao
# ---------------------------------------------------------------------
function New-RhPontoRestauracao([string]$Descricao) {
    try { Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop } catch {}
    $null = & vssadmin.exe resize shadowstorage "/for=$env:SystemDrive" "/on=$env:SystemDrive" /maxsize=10GB 2>&1
    $null = & reg.exe add 'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore' /v SystemRestorePointCreationFrequency /t REG_DWORD /d 0 /f 2>&1
    try {
        Checkpoint-Computer -Description $Descricao -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop -WarningAction SilentlyContinue
        Write-RhLog "Ponto de restauração criado: $Descricao" 'Green'
        return $true
    } catch {
        Write-RhLog "Ponto de restauração não criado: $($_.Exception.Message)" 'Yellow'
        return $false
    }
}
