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
# Itens do kit AllyOS (Prompt 2) - usa as mesmas funcoes do sistema
$temComum = $false
try {
    . (Join-Path $RhRaiz 'Comum.ps1')
    . (Join-Path $RhRaiz 'Componentes.ps1')
    . (Join-Path $RhRaiz 'Sessao.ps1')
    . (Join-Path $RhRaiz 'Ajustes.ps1')
    $temComum = $true
} catch {}

Secao '11. Componentes dos jogos'
if ($temComum) {
    $progs = Get-RhProgramasInstalados
    foreach ($c in $Cfg.Componentes) {
        Item (Test-RhComponente $c $progs) "$($c.Nome)" $(if ((Get-RhEstado "Comp_$($c.Id)") -eq 'falhou') { 'o 1º boot não conseguiu: use "Instalar o que faltou"' } else { '' })
    }
    Item (Test-RhDotNet35) '.NET Framework 3.5 (jogos antigos)'
    $runSteam = "$(Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' 'Steam')"
    Item ($runSteam -match '(?i)steam\.exe"?\s+-silent') 'Steam abre escondida na bandeja' $runSteam
} else { Item $false 'Funções do RhWinOS (C:\RhWinOS\Comum.ps1) não encontradas' }

Secao '12. Apps de jogo da Microsoft Store'
foreach ($a in @($Cfg.Loja | Where-Object { $_.Pacote -notin @('Microsoft.GamingApp', 'Microsoft.GamingServices') })) {
    $p = @(Get-AppxPackage -AllUsers -Name $a.Pacote)
    Item ($p.Count -gt 0) "$($a.Nome) instalado" (($p | Select-Object -First 1).Version)
}

Secao '13. Desempenho (kit AllyOS)'
$vbs = $null
try { $vbs = (Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop).VirtualizationBasedSecurityStatus } catch {}
$hvci = Valor 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' 'Enabled'
Item ($vbs -ne 2 -and $hvci -ne 1) 'VBS / Integridade da memória (HVCI) desligados' ("VBS={0}, HVCI={1}; vale depois de reiniciar" -f $(if ($null -eq $vbs) { '?' } else { $vbs }), $hvci)
Item ((Valor 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' 'VerifiedAndReputablePolicyState') -eq 0) 'Controle Inteligente de Aplicativos desligado'
Item ((Valor 'HKLM:\SOFTWARE\Microsoft\FTH' 'Enabled') -eq 0) 'FTH (Fault Tolerant Heap) desligado'
$fsoFlags = 0
foreach ($lk in 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers', 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers') {
    $it = Get-Item -LiteralPath $lk
    if ($it) { foreach ($n in $it.GetValueNames()) { if ("$($it.GetValue($n))" -match 'DISABLEDXMAXIMIZEDWINDOWEDMODE') { $fsoFlags++ } } }
}
$fse = Valor 'HKCU:\System\GameConfigStore' 'GameDVR_FSEBehaviorMode'
Item ($fse -eq 0 -and $fsoFlags -eq 0 -and $dx -match 'SwapEffectUpgradeEnable=1') 'Tela cheia sem bordas otimizada (otimizações de tela cheia e de jogos em janela)' ("jogos com opt-out: {0}" -f $fsoFlags)
Item ((Valor 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\D3D Shader Cache' 'Autorun') -eq 0) 'Cache de shaders protegido (limpeza automática não apaga)'
$anim = "$(Valor 'HKCU:\Control Panel\Desktop\WindowMetrics' 'MinAnimate')"
Item ((Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects' 'VisualFXSetting') -eq 3 -and $anim -eq '0' -and (Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced' 'TaskbarAnimations') -eq 0) 'Animações do Windows desligadas'
$tExist = 0; $tOff = 0
foreach ($t in $Cfg.TarefasDesligar) {
    $tk = Get-ScheduledTask -TaskPath ((Split-Path -Parent $t).TrimEnd('\') + '\') -TaskName (Split-Path -Leaf $t) -ErrorAction SilentlyContinue
    if ($tk) { $tExist++; if ($tk.State -eq 'Disabled') { $tOff++ } }
}
Item ($tOff -eq $tExist) 'Tarefas de fundo desligadas' ("{0} de {1} que existem nesta versão (lista com {2})" -f $tOff, $tExist, $Cfg.TarefasDesligar.Count)
$trim = (& fsutil.exe behavior query DisableDeleteNotify) -join ' '
Item ($trim -match 'NTFS DisableDeleteNotify\s*=\s*0') 'TRIM do SSD ligado'
$res = $null
try { $res = "$((Get-WindowsReservedStorageState -ErrorAction Stop).ReservedStorageState)" } catch {}
Item ($res -match 'Disabled' -or (Valor 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\ReserveManager' 'ShippedWithReserves') -eq 0) 'Armazenamento reservado desligado' $res
Item ($temComum -and [string](Get-RhEstado 'AjustesCompletosBuild') -eq [string]$so.BuildNumber) 'Limpeza do WinSxS e otimizações completas nesta versão do Windows' ("feito na build {0}" -f (Get-RhEstado 'AjustesCompletosBuild'))
$mpp = $null
try { $mpp = Get-MpPreference -ErrorAction Stop } catch {}
if ($mpp -and $temComum) {
    $exAtuais = @{}
    foreach ($x in @($mpp.ExclusionPath)) { if ($x) { $exAtuais[$x.TrimEnd('\').ToLower()] = $true } }
    $pj = @(Get-RhExclusoesDefender)
    $falta = @($pj | Where-Object { -not $exAtuais.ContainsKey($_.TrimEnd('\').ToLower()) })
    Item ($falta.Count -eq 0) 'Defender não escaneia jogos e caches de shader (steamapps, XboxGames, D3DSCache, NVIDIA/AMD, SCSKiller)' $(if ($falta.Count -eq 0) { "{0} pasta(s); o Defender continua ligado" -f $pj.Count } else { "faltam: " + (($falta | Select-Object -First 3) -join '; ') })
    Item ($mpp.ScanAvgCPULoadFactor -le 20 -and $mpp.EnableLowCpuPriority) 'Defender usa no máximo ~20% da CPU nas verificações' ("{0}%" -f $mpp.ScanAvgCPULoadFactor)
} else { Item $false 'Defender: não consegui ler as preferências' 'abra como administrador' }
Item ((Valor 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile' 'SystemResponsiveness') -eq 10 -and (Valor 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games' 'GPU Priority') -eq 8) 'Prioridade de jogos (MMCSS) ajustada'
Item ((Valor 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem' 'LongPathsEnabled') -eq 1) 'Caminhos longos ligados (mods e jogos grandes)'
Item ((Valor 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize' 'StartupDelayInMSec') -eq 0) 'Inicialização sem atraso'

Secao '14. Tela e placa de vídeo'
if ($temComum) {
    $tx = Get-RhTaxaTela
    Item ($tx.Atual -gt 0 -and $tx.Atual -ge $tx.Maxima) 'Tela na maior taxa de atualização' ("{0} Hz (máxima {1} Hz)" -f $tx.Atual, $tx.Maxima)
    if (Test-RhDuasPlacas) {
        $gp = Get-Item -LiteralPath 'HKCU:\Software\Microsoft\DirectX\UserGpuPreferences'
        $nAlto = 0
        if ($gp) { foreach ($n in $gp.GetValueNames()) { if ($n -ne 'DirectXUserGlobalSettings' -and "$($gp.GetValue($n))" -match 'GpuPreference=2') { $nAlto++ } } }
        $temJogo = @(Get-RhPastasJogos -SoExistentes | Where-Object { @(Get-ChildItem -LiteralPath $_ -Recurse -Filter '*.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1).Count -gt 0 }).Count -gt 0
        Item ($nAlto -gt 0 -or -not $temJogo) 'Jogos na placa dedicada (PC com duas placas)' $(if ($temJogo) { "$nAlto jogo(s)/app(s) em Alto desempenho" } else { 'nenhum jogo instalado ainda; marca sozinho a cada login' })
    } else {
        Item $true 'Jogos na placa dedicada' 'PC com uma placa só: não precisa'
    }
}

Secao '15. Apps do kit'
if ($temComum) {
    Item (Test-RhAppKit 'Winhance') 'Winhance instalado'
    $whCfg = Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) 'RhWinOS - Ajustes\RhWinOS.winhance'
    Item (Test-Path $whCfg) 'Configuração RhWinOS.winhance pronta para importar' $whCfg
    foreach ($ap in @(@{ N = 'HelixSR'; R = 'HelixSR' }, @{ N = 'SCSKiller'; R = 'SCSKiller' }, @{ N = 'NvidiaApp'; R = 'NVIDIA App' })) {
        if (Test-RhAppSuportado $ap.N) { Item (Test-RhAppKit $ap.N) "$($ap.R) instalado" }
        else { Item $true "$($ap.R)" 'não serve para esta placa: não precisa' }
    }
    $lsx = Join-Path $env:LOCALAPPDATA 'Lossless Scaling\Settings.xml'
    $alvo = ''
    if (Test-Path $lsx) { $m = [regex]::Match((Get-Content $lsx -Raw), '<LSFG3Target>(\d+)</LSFG3Target>'); if ($m.Success) { $alvo = $m.Groups[1].Value } }
    $lsInst = [bool](Get-RhPastaLossless 2>$null)
    Item (Test-Path $lsx) 'Lossless Scaling configurado (LSFG 3, alvo = Hz da tela)' ("alvo {0} FPS; {1}" -f $alvo, $(if ($lsInst) { 'instalado' } else { 'instale pela Steam: 1 clique depois do login (app pago)' }))
}

Secao '16. Manutenção automática'
foreach ($t in @(
        @{ N = 'Manter'; R = 'Manutenção a cada inicialização (e reaplicar depois de atualização grande)' }
        @{ N = 'Sessao'; R = 'Ajustes a cada login (tela, placa, Steam, Lossless)' }
        @{ N = 'PontoRestauracaoSemanal'; R = 'Ponto de restauração semanal (domingo, na tomada)' }
        @{ N = 'AtualizarApps'; R = 'Atualização semanal dos apps (quarta 03:30, na tomada, sem drivers)' }
        @{ N = 'LimpezaSemanal'; R = 'Limpeza semanal do SSD (sábado, na tomada)' })) {
    $tk = Get-ScheduledTask -TaskPath '\RhWinOS\' -TaskName $t.N -ErrorAction SilentlyContinue
    Item ($tk -and $tk.State -ne 'Disabled') $t.R
}
$rp = @()
try { $rp = @(Get-ComputerRestorePoint -ErrorAction Stop | Where-Object { $_.Description -like 'RhWinOS*' }) } catch {}
$concluido = (Valor 'HKLM:\SOFTWARE\RhWinOS' 'Concluido') -eq 1
Item (@($rp | Where-Object { $_.Description -like 'RhWinOS pronto*' }).Count -gt 0 -or -not $concluido) 'Ponto de restauração "RhWinOS pronto (tudo configurado)"' ("{0} ponto(s) do RhWinOS" -f $rp.Count)
$wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
Item ((Valor $wu 'SetActiveHours') -eq 1 -and (Valor $wu 'ActiveHoursStart') -eq 8 -and (Valor $wu 'ActiveHoursEnd') -eq 2) 'Windows Update não reinicia entre 8h e 2h'
$ss = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'
$ssPol = $null -ne (Valor 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\StorageSense' 'AllowStorageSenseGlobal')
Item ((Valor $ss '01') -eq 1 -and (Valor $ss '2048') -eq 7 -and (Valor $ss '256') -eq 30 -and (Valor $ss '32') -eq 0 -and -not $ssPol) 'Sensor de Armazenamento semanal (temporários, lixeira > 30 dias, nunca apaga Downloads)' 'pode mudar em Configurações > Armazenamento'
$pastaAj = Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) 'RhWinOS - Ajustes'
$nLnk = @(Get-ChildItem -LiteralPath $pastaAj -Filter '*.lnk' -ErrorAction SilentlyContinue).Count
Item ($nLnk -ge 12) 'Pasta "RhWinOS - Ajustes" na área de trabalho' ("{0} atalhos" -f $nLnk)
Item (Test-Path (Join-Path ([Environment]::GetFolderPath('CommonDesktopDirectory')) 'RhWinOS - Reaplicar otimizações.lnk')) 'Atalho "RhWinOS - Reaplicar otimizações"'
$mc = Valor 'HKLM:\SOFTWARE\RhWinOS' 'MinhasConfiguracoes'
Item ($mc -eq 'ok' -or -not $concluido) 'MinhasConfiguracoes (backup .zip do pendrive) conferida no 1º boot' $(if ($mc -eq 'ok') { 'restaurada ou sem .zip' } else { 'ainda não' })

Secao '17. Sem Killer'
$kil = @()
foreach ($n in $Cfg.KillerServicos) {
    $s = Get-Service -Name $n -ErrorAction SilentlyContinue
    if (-not $s) { $s = Get-Service -DisplayName $n -ErrorAction SilentlyContinue }
    if ($s -and $s.StartType -ne 'Disabled') { $kil += $s.Name }
}
Item ($kil.Count -eq 0) 'Sem serviços do Killer (o driver de rede fica)' ($kil -join ', ')

Secao '18. Optimize e Tweaks do kit AllyOS'
# todas as entradas de registro do Config.psd1 (as marcadas Opcional o Windows pode proteger)
$m32 = [int64]4294967295
$regTot = 0; $regOk = 0; $regFalta = New-Object System.Collections.Generic.List[string]
foreach ($e in $Cfg.Registro) {
    if ($e.Opcional) { continue }
    $regTot++
    $atual = Valor ('{0}:\{1}' -f $e.Raiz, $e.Chave) $e.Nome
    $igual = $false
    switch ($e.Tipo) {
        'Remover' { $igual = ($null -eq $atual) }
        'DWord'   { if ($null -ne $atual) { try { $igual = (([int64]$atual -band $m32) -eq ([int64]$e.Valor -band $m32)) } catch {} } }
        'String'  { $igual = ("$atual" -eq "$($e.Valor)") }
        'Binary'  { if ($atual -is [byte[]]) { $igual = ((($atual | ForEach-Object { $_.ToString('X2') }) -join '') -eq "$($e.Valor)".ToUpper()) } }
    }
    if ($igual) { $regOk++ } else { $regFalta.Add($e.Nome) }
}
Item ($regOk -eq $regTot) 'Registro do kit (telemetria, IA, busca, visual, jogos, VBS, privacidade, SSD)' $(if ($regOk -eq $regTot) { "$regOk de $regTot" } else { "$regOk de $regTot; diferentes: " + (($regFalta | Select-Object -First 5) -join ', ') })
$rc = $null
try { $rc = Get-WindowsOptionalFeature -Online -FeatureName 'Recall' -ErrorAction Stop } catch {}
Item ($null -eq $rc -or "$($rc.State)" -match '^Disabled') 'Recall removido' $(if ($rc) { "$($rc.State)" } else { 'não existe nesta versão' })
$od = @((Join-Path $env:LOCALAPPDATA 'Microsoft\OneDrive\OneDrive.exe'), (Join-Path $env:ProgramFiles 'Microsoft OneDrive\OneDrive.exe'), (Join-Path ${env:ProgramFiles(x86)} 'Microsoft OneDrive\OneDrive.exe')) | Where-Object { Test-Path -LiteralPath $_ }
Item (@($od).Count -eq 0) 'OneDrive desinstalado' ($od -join '; ')
$fsk = 'HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem'
$la = Valor $fsk 'NtfsDisableLastAccessUpdate'
Item ($null -ne $la -and ([int64]$la -band 1) -eq 1) 'NTFS sem gravar "último acesso" em cada leitura'
Item ((Valor $fsk 'NtfsDisable8dot3NameCreation') -eq 1) 'NTFS sem nomes curtos 8.3'
$ramKb = [uint64]((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1KB)
$split = Valor 'HKLM:\SYSTEM\CurrentControlSet\Control' 'SvcHostSplitThresholdInKB'
Item ($null -ne $split -and ([int64]$split -band $m32) -ge ($ramKb - 1024)) 'Serviços do Windows agrupados (svchost conforme a RAM)' ("{0} KB" -f $split)
if ($temComum) {
    $hvUso = @(Get-RhRecursosHypervisor)
    $bcd = (& bcdedit.exe /enum '{current}' 2>&1) -join "`n"
    if ($hvUso.Count -gt 0) { Item $true 'Hypervisor' ("fica ligado: {0} está ativado" -f ($hvUso -join ', ')) }
    else { Item ($bcd -match '(?im)^hypervisorlaunchtype\s+Off') 'Hypervisor desligado na inicialização (sem WSL 2/Hyper-V ativados)' 'vale depois de reiniciar' }
}
$bl = $null
try { $bl = Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftVolumeEncryption' -ClassName Win32_EncryptableVolume -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction Stop } catch {}
$blTxt = switch ($bl.ConversionStatus) { 0 { 'descriptografado' } 1 { 'criptografado' } 2 { 'criptografando' } 3 { 'descriptografando (em segundo plano)' } default { 'sem BitLocker nesta edição' } }
Item ($null -eq $bl -or $bl.ConversionStatus -in @(0, 3)) 'BitLocker desligado no disco do Windows' $blTxt
$priSep = Valor 'HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl' 'Win32PrioritySeparation'
Item ($priSep -eq 38) 'Prioridade do programa em primeiro plano (0x26)'
Item ((Valor 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled') -eq 0) 'Inicialização rápida desligada (desligar = desligar de verdade)'

# ---------------------------------------------------------------------
Secao 'Estado do 1º boot'
$est = 'HKLM:\SOFTWARE\RhWinOS'
$conc = Valor $est 'Concluido'
Item ($conc -eq 1) '1º boot concluído (driver de vídeo, componentes, Xbox e apps)' ("{0}" -f (Valor $est 'ConcluidoEm'))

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
