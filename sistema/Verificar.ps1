# =====================================================================
# RhWinOS - Verificar: mostra ✅ / ❌ para cada item do sistema.
# Clique duas vezes em "Verificar RhWinOS" na área de trabalho
# (ou botão direito neste arquivo > Executar com o PowerShell).
# =====================================================================
$ErrorActionPreference = 'SilentlyContinue'

# ---- precisa de administrador para ler tudo ----
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$admin = ([Security.Principal.WindowsPrincipal]$id).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    try {
        Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -Verb RunAs `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
        exit
    } catch {
        Write-Host 'Sem permissão de administrador: alguns itens podem aparecer como ❌.' -ForegroundColor Yellow
    }
}

try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
try { $Host.UI.RawUI.WindowTitle = 'RhWinOS - Verificar' } catch {}

$OK = [char]::ConvertFromUtf32(0x2705)
$NO = [char]::ConvertFromUtf32(0x274C)
$RhRaiz = Join-Path $env:SystemDrive 'RhWinOS'
$cfgArq = Join-Path $RhRaiz 'Config.psd1'
$Cfg = $null
if (Test-Path $cfgArq) { $Cfg = Import-PowerShellDataFile -Path $cfgArq }

$script:Total = 0
$script:Falhas = 0
$script:Relatorio = New-Object System.Collections.Generic.List[string]

function Secao([string]$Titulo) {
    Write-Host ''
    Write-Host "== $Titulo ==" -ForegroundColor Cyan
    $script:Relatorio.Add('')
    $script:Relatorio.Add("== $Titulo ==")
}

function Item([bool]$Passou, [string]$Texto, [string]$Detalhe = '') {
    $script:Total++
    if (-not $Passou) { $script:Falhas++ }
    $sinal = if ($Passou) { $OK } else { $NO }
    $cor = if ($Passou) { 'Green' } else { 'Red' }
    $linha = "  $sinal  $Texto"
    if ($Detalhe) { $linha += "  ($Detalhe)" }
    Write-Host $linha -ForegroundColor $cor
    $script:Relatorio.Add($linha)
}

function Valor([string]$Chave, [string]$Nome) {
    try { return (Get-ItemProperty -Path $Chave -Name $Nome -ErrorAction Stop).$Nome } catch { return $null }
}

function InicioServico([string]$Nome) {
    $v = Valor "HKLM:\SYSTEM\CurrentControlSet\Services\$Nome" 'Start'
    return $v
}

function TextoInicio($v) {
    switch ($v) { 0 { 'Boot' } 1 { 'Sistema' } 2 { 'Automático' } 3 { 'Manual' } 4 { 'Desativado' } default { 'não existe' } }
}

Write-Host ''
Write-Host '  ==========================================' -ForegroundColor Cyan
Write-Host '   RhWinOS - verificação do sistema' -ForegroundColor Cyan
Write-Host '  ==========================================' -ForegroundColor Cyan
$so = Get-CimInstance Win32_OperatingSystem
Write-Host ("  {0}  (build {1})" -f $so.Caption, $so.BuildNumber)
$script:Relatorio.Add("RhWinOS - Verificar - $(Get-Date -Format 'dd/MM/yyyy HH:mm')")
$script:Relatorio.Add("$($so.Caption) build $($so.BuildNumber)")

# ---------------------------------------------------------------------
Secao '1. Instalação automática'
$loc = (Get-WinSystemLocale).Name
Item ($loc -eq 'pt-BR') 'Idioma/região do sistema pt-BR' $loc
$ui = (Get-UICulture).Name
Item ($ui -eq 'pt-BR') 'Idioma da interface pt-BR' $ui
$tips = @((Get-WinUserLanguageList) | ForEach-Object { $_.InputMethodTips })
Item ($tips -contains '0416:00010416') 'Teclado Português (Brasil ABNT2)' ($tips -join ', ')
$tz = (Get-TimeZone).Id
Item ($tz -eq 'E. South America Standard Time') 'Fuso America/Sao_Paulo (Brasília)' $tz
$u = Get-LocalUser -Name $env:USERNAME
$local = ($u -and "$($u.PrincipalSource)" -eq 'Local')
Item $local 'Conta local (sem conta Microsoft)' "$env:USERNAME"
$priv = Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OOBE' 'DisablePrivacyExperience'
Item ($priv -eq 1) 'Telas de privacidade puladas'
$mo = Valor 'HKLM:\SYSTEM\Setup\MoSetup' 'AllowUpgradesWithUnsupportedTPMOrCPU'
Item ($mo -eq 1) 'Liberado para PCs que o Windows 11 recusa (TPM, Secure Boot, CPU, RAM)'

# ---------------------------------------------------------------------
Secao '2. Sem Winhanced'
$achouW = @()
foreach ($p in @("$env:ProgramFiles", "${env:ProgramFiles(x86)}", "$env:ProgramData", "$env:SystemDrive\Users")) {
    if (-not $p -or -not (Test-Path $p)) { continue }
    $achouW += @(Get-ChildItem -Path $p -Directory -Filter '*Winhanced*' -ErrorAction SilentlyContinue | Select-Object -First 3)
}
$achouW += @(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' |
    Where-Object { "$($_.DisplayName)" -match '(?i)winhanced' })
$achouW += @(Get-AppxPackage -AllUsers | Where-Object { $_.Name -match '(?i)winhanced' })
$achouW += @(Get-ScheduledTask | Where-Object { $_.TaskName -match '(?i)winhanced' })
Item ($achouW.Count -eq 0) 'Winhanced não está instalado'

# ---------------------------------------------------------------------
Secao '3. Sem ASUS e sem Acer'
$pad = '(?i)\b(asus|asustek|acer|armoury)\b'
$apps = @(Get-AppxPackage -AllUsers | Where-Object { $_.Name -match $pad -or $_.Publisher -match $pad -or $_.Name -like 'B9ECED6F.*' -or $_.Name -like 'AcerIncorporated.*' })
Item ($apps.Count -eq 0) 'Nenhum app ASUS/Acer (Armoury Crate, MyASUS, Acer...)' (($apps | ForEach-Object { $_.Name }) -join ', ')
$svc = @(Get-CimInstance Win32_Service | Where-Object { $_.Name -match $pad -or $_.DisplayName -match $pad -or "$($_.PathName)" -match '(?i)\\(asus|asustek|acer|armoury[^\\]*)\\' })
Item ($svc.Count -eq 0) 'Nenhum serviço ASUS/Acer (System Analysis, System Diagnosis...)' (($svc | ForEach-Object { $_.Name }) -join ', ')
$progs = @(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*' |
    Where-Object { $_.DisplayName -and ("$($_.Publisher)" -match $pad -or "$($_.DisplayName)" -match $pad) })
Item ($progs.Count -eq 0) 'Nenhum programa ASUS/Acer instalado' (($progs | ForEach-Object { $_.DisplayName }) -join ', ')
$drv = @()
try { $drv = @(Get-WindowsDriver -Online -ErrorAction Stop | Where-Object { "$($_.ProviderName)" -match $pad }) } catch {}
Item ($drv.Count -eq 0) 'Nenhum driver ASUS/Acer' (($drv | ForEach-Object { "$($_.Driver) $($_.ClassName)" }) -join ', ')
$wpbt = Valor 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' 'DisableWpbtExecution'
Item ($wpbt -eq 1) 'Instaladores escondidos na BIOS bloqueados (WPBT)'

# ---------------------------------------------------------------------
Secao '4. Placa de vídeo (driver oficial)'
$gpus = @(Get-CimInstance Win32_PnPEntity | Where-Object {
    $_.PNPDeviceID -like 'PCI\VEN_*' -and ($_.PNPClass -eq 'Display' -or (@($_.CompatibleID) -match '^PCI\\CC_03').Count -gt 0)
})
if ($gpus.Count -eq 0) { Item $false 'Nenhuma placa de vídeo encontrada' }
foreach ($g in $gpus) {
    $ven = ''; $dev = ''
    if ($g.PNPDeviceID -match 'VEN_([0-9A-Fa-f]{4})&DEV_([0-9A-Fa-f]{4})') { $ven = $Matches[1].ToUpper(); $dev = $Matches[2].ToUpper() }
    $fab = switch ($ven) { '8086' { 'Intel' } '1002' { 'AMD' } '10DE' { 'NVIDIA' } default { "VEN_$ven" } }
    $forn = ''; $versao = ''
    try {
        $props = Get-PnpDeviceProperty -InstanceId $g.PNPDeviceID -KeyName 'DEVPKEY_Device_DriverProvider', 'DEVPKEY_Device_DriverVersion' -ErrorAction Stop
        foreach ($p in $props) {
            if ($p.KeyName -eq 'DEVPKEY_Device_DriverProvider') { $forn = "$($p.Data)" }
            if ($p.KeyName -eq 'DEVPKEY_Device_DriverVersion') { $versao = "$($p.Data)" }
        }
    } catch {}
    $padF = switch ($fab) { 'Intel' { 'Intel' } 'AMD' { 'Advanced Micro Devices|AMD|ATI' } 'NVIDIA' { 'NVIDIA' } default { '^$' } }
    $okG = ($forn -match $padF) -and ("$($g.Status)" -eq 'OK' -or -not $g.Status)
    Item $okG ("{0} DEV_{1}: {2}" -f $fab, $dev, $g.Name) ("driver: {0} {1}" -f $forn, $versao)
}

# ---------------------------------------------------------------------
Secao '5. SysMain'
$sm = Get-Service -Name SysMain
Item ($sm -and $sm.Status -ne 'Running' -and (InicioServico 'SysMain') -eq 4) 'SysMain parado e Desativado' ("{0}, {1}" -f $sm.Status, (TextoInicio (InicioServico 'SysMain')))

# ---------------------------------------------------------------------
Secao '6. Serviços'
if ($Cfg) {
    foreach ($s in $Cfg.ServicosDesativar) {
        if ($s.Nome -eq 'SysMain') { continue }
        $v = InicioServico $s.Nome
        if ($null -eq $v) { Item $true "$($s.Rotulo)" 'não existe nesta versão do Windows'; continue }
        $okS = ($v -eq 4)
        if ($okS -and $s.PorUsuario) {
            $inst = @(Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Services' | Where-Object { $_.PSChildName -like "$($s.Nome)_*" })
            foreach ($i in $inst) { if ((Valor $i.PSPath 'Start') -ne 4) { $okS = $false } }
        }
        Item $okS "$($s.Rotulo) desativado" (TextoInicio $v)
    }
    foreach ($s in $Cfg.ServicosManual) {
        $v = InicioServico $s.Nome
        if ($null -eq $v) { Item $true "$($s.Rotulo) em Manual" 'não instalado'; continue }
        Item ($v -eq 3) "$($s.Rotulo) em Manual" (TextoInicio $v)
    }
    Write-Host '  -- serviços que NÃO podem estar desativados --' -ForegroundColor DarkCyan
    foreach ($s in $Cfg.ServicosIntocaveis) {
        $v = InicioServico $s.Nome
        if ($null -eq $v) { continue }
        Item ($v -ne 4) "$($s.Rotulo) intacto" (TextoInicio $v)
    }
} else {
    Item $false 'Config.psd1 do RhWinOS não encontrado' $cfgArq
}

# ---------------------------------------------------------------------
Secao '7. Opções de energia'
$planos = @()
foreach ($l in (& powercfg.exe /list)) {
    if ("$l" -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})\s*\(([^)]*)\)') {
        $planos += [pscustomobject]@{ Guid = $Matches[1].ToLower(); Nome = $Matches[2] }
    }
}
foreach ($pl in $planos) {
    $q = (& powercfg.exe /query $pl.Guid 54533251-82be-4824-96c1-47b60b740d00 bc5038f7-23e0-4960-96da-33abaf5935ec) -join "`n"
    $hex = @([regex]::Matches($q, '0x([0-9a-fA-F]{8})') | ForEach-Object { [Convert]::ToInt32($_.Groups[1].Value, 16) })
    $ac = $null; $dc = $null
    if ($hex.Count -ge 2) { $ac = $hex[$hex.Count - 2]; $dc = $hex[$hex.Count - 1] }
    Item ($ac -eq 90 -and $dc -eq 90) ("Estado máximo do processador 90% - {0}" -f $pl.Nome) ("tomada {0}%, bateria {1}%" -f $ac, $dc)
}
$ativo = (& powercfg.exe /getactivescheme) -join ' '
$guidAtivo = ''
if ($ativo -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { $guidAtivo = $Matches[1].ToLower() }
$alto = @('8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c', '5a1e7f00-4b2d-4c3e-9a10-52480000a001')
Item ($alto -contains $guidAtivo) 'Plano ativo = Alto desempenho' (($planos | Where-Object { $_.Guid -eq $guidAtivo }).Nome)

# ---------------------------------------------------------------------
Secao '8. Ajustes de jogo'
$gm = Valor 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled'
Item ($gm -ne 0) 'Modo de Jogo ligado'
$hags = Valor 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode'
Item ($hags -eq 2) 'Agendamento de GPU acelerado por hardware ligado' 'vale depois de reiniciar, se a placa suportar'
$dx = "$(Valor 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences' 'DirectXUserGlobalSettings')"
Item ($dx -match 'VRROptimizeEnable=1') 'Taxa de atualização variável ligada'
$dvr1 = Valor 'HKCU:\System\GameConfigStore' 'GameDVR_Enabled'
$dvr2 = Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'AppCaptureEnabled'
$dvr3 = Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR' 'HistoricalCaptureEnabled'
Item ($dvr1 -eq 0 -and $dvr2 -eq 0 -and $dvr3 -ne 1) 'Game DVR / gravação em segundo plano desligados'
$run = @()
foreach ($k in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run')) {
    $props = (Get-ItemProperty -Path $k).PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' }
    foreach ($p in $props) { $run += $p.Name }
}
$inuteis = @($run | Where-Object { $_ -match '(?i)onedrive|teams|edge|copilot|skype|spotify' })
$sb = Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'StartupBoostEnabled'
$xs = Valor 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\Microsoft.GamingApp_8wekyb3d8bbwe\Xbox.App.Tasks.FullTrustComponent' 'State'
Item ($inuteis.Count -eq 0 -and $sb -eq 0 -and $xs -ne 2) 'Apps de inicialização inúteis desligados' ("no login: {0}" -f (($run | Sort-Object -Unique) -join ', '))
$tel = Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection' 'AllowTelemetry'
Item ($tel -eq 0 -and (InicioServico 'DiagTrack') -eq 4) 'Telemetria no mínimo'

# ---------------------------------------------------------------------
Secao '9. Xbox'
$xa = @(Get-AppxPackage -AllUsers -Name 'Microsoft.GamingApp')
Item ($xa.Count -gt 0) 'App Xbox instalado' (($xa | Select-Object -First 1).Version)
$gs = @(Get-AppxPackage -AllUsers -Name 'Microsoft.GamingServices')
$gsv = Get-Service -Name GamingServices
Item ($gs.Count -gt 0 -or $gsv) 'Gaming Services instalado' (($gs | Select-Object -First 1).Version)
$appInicial = "$(Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\GamingConfiguration' 'GamingHomeApp')"
Item ($appInicial -like 'Microsoft.GamingApp_8wekyb3d8bbwe!*') 'Modo Xbox: app Xbox como aplicativo inicial' 'vale se esta versão do Windows tiver o Modo Xbox'
$forma = Valor 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\OEM' 'DeviceForm'
Item ($forma -ne 46) 'Modo Xbox não entra sozinho ao ligar (abre a área de trabalho)'

# ---------------------------------------------------------------------
Secao '10. Windows Defender'
$defOk = $false; $defDet = ''
try {
    $mp = Get-MpComputerStatus -ErrorAction Stop
    $defOk = [bool]$mp.AntivirusEnabled -and [bool]$mp.RealTimeProtectionEnabled
    $defDet = "antivírus={0}, tempo real={1}" -f $mp.AntivirusEnabled, $mp.RealTimeProtectionEnabled
} catch {}
if (-not $defOk) {
    try {
        $mp = Get-CimInstance -Namespace 'root/Microsoft/Windows/Defender' -ClassName MSFT_MpComputerStatus -ErrorAction Stop
        if ([bool]$mp.AntivirusEnabled -and [bool]$mp.RealTimeProtectionEnabled) { $defOk = $true; $defDet = 'via WMI' }
    } catch {}
}
if (-not $defOk) {
    foreach ($av in @(Get-CimInstance -Namespace 'root/SecurityCenter2' -ClassName AntiVirusProduct)) {
        if ("$($av.displayName)" -match 'Defender') {
            $estado = ([int]$av.productState -shr 8) -band 0xFF
            if ($estado -eq 0x10 -or $estado -eq 0x11) { $defOk = $true; $defDet = 'via Central de Segurança' }
        }
    }
}
$wd = Get-Service -Name WinDefend
Item ($defOk -and $wd -and $wd.Status -eq 'Running') 'Microsoft Defender ligado (proteção em tempo real)' $defDet

# ---------------------------------------------------------------------
Secao 'Estado do 1º boot'
$est = 'HKLM:\SOFTWARE\RhWinOS'
$conc = Valor $est 'Concluido'
Item ($conc -eq 1) '1º boot concluído (driver de vídeo + Xbox + Gaming Services)' ("{0}" -f (Valor $est 'ConcluidoEm'))

Write-Host ''
$passou = $script:Total - $script:Falhas
$resumo = "Resultado: $passou de $($script:Total) itens OK"
if ($script:Falhas -eq 0) { Write-Host "  $OK $resumo" -ForegroundColor Green } else { Write-Host "  $NO $resumo ($($script:Falhas) com problema)" -ForegroundColor Yellow }
$script:Relatorio.Add('')
$script:Relatorio.Add($resumo)
try {
    $logs = Join-Path $RhRaiz 'logs'
    if (-not (Test-Path $logs)) { New-Item -ItemType Directory -Path $logs -Force | Out-Null }
    $arq = Join-Path $logs ("Verificar-{0}.txt" -f (Get-Date -Format 'yyyyMMdd-HHmm'))
    [IO.File]::WriteAllLines($arq, $script:Relatorio, (New-Object System.Text.UTF8Encoding($true)))
    Write-Host "  Relatório salvo em $arq" -ForegroundColor DarkGray
} catch {}
Write-Host ''
Read-Host 'Pressione Enter para fechar'
