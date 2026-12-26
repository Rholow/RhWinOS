# =====================================================================
# RhWinOS - 1o boot (roda em todo login, elevado, ate concluir tudo)
#   1. ajustes do usuario (Modo de Jogo, DVR, VRR, Modo Xbox...)
#   2. espera internet (se nao tiver, tenta no proximo login)
#   3. driver oficial da placa de video (Intel / AMD / NVIDIA)
#   4. app Xbox + Gaming Services pela winget
#   5. energia de novo (90% / Alto desempenho) depois do driver
#   6. limpeza ASUS/Acer
# =====================================================================
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
. (Join-Path $RhRaiz 'Drivers-GPU.ps1')
Set-RhLog 'PrimeiroBoot.log'

$mutex = New-Object System.Threading.Mutex($false, 'Global\RhWinOS-PrimeiroBoot')
if (-not $mutex.WaitOne(0)) { exit 0 }

try { $Host.UI.RawUI.WindowTitle = 'RhWinOS - preparando o sistema (não feche)' } catch {}
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}

function Show-RhAviso([string]$Texto, [string]$Titulo = 'RhWinOS', [int]$Icone = 64) {
    try {
        $sh = New-Object -ComObject WScript.Shell
        return $sh.Popup($Texto, 0, $Titulo, $Icone)
    } catch { return $null }
}

function Test-RhInternet {
    foreach ($u in @('http://www.msftconnecttest.com/connecttest.txt', 'https://www.microsoft.com/')) {
        try {
            $r = Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
            if ($r.StatusCode -ge 200 -and $r.StatusCode -lt 400) { return $true }
        } catch {}
    }
    return $false
}

function Get-RhWinget {
    for ($i = 0; $i -lt 40; $i++) {
        $c = Get-Command winget.exe -ErrorAction SilentlyContinue
        if ($c) { return $c.Source }
        $p = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
        if (Test-Path $p) { return $p }
        if ($i -eq 0 -or $i -eq 10) {
            try { Add-AppxPackage -RegisterByFamilyName -MainPackage 'Microsoft.DesktopAppInstaller_8wekyb3d8bbwe' -ErrorAction Stop } catch {}
        }
        Start-Sleep -Seconds 15
    }
    return $null
}

function Install-RhXbox {
    $wg = Get-RhWinget
    if (-not $wg) {
        Write-RhLog 'winget ainda não está disponível; tento no próximo login.' 'Yellow'
        return $false
    }
    Write-RhLog "winget: $wg"
    $null = & $wg source update --disable-interactivity 2>&1
    $apps = @(
        @{ Id = '9MV0B5HZVK9Z'; Nome = 'Xbox';            Pacote = 'Microsoft.GamingApp' }
        @{ Id = '9MWPM2CQNLHN'; Nome = 'Gaming Services'; Pacote = 'Microsoft.GamingServices' }
    )
    $tudo = $true
    foreach ($a in $apps) {
        Write-RhLog "Instalando/atualizando $($a.Nome) pela winget..." 'Cyan'
        & $wg install --id $a.Id --source msstore --exact --silent --accept-package-agreements --accept-source-agreements --disable-interactivity
        $codigo = $LASTEXITCODE
        Write-RhLog "  winget terminou com código $codigo"
        Start-Sleep -Seconds 5
        $tem = @(Get-AppxPackage -AllUsers -Name $a.Pacote -ErrorAction SilentlyContinue).Count -gt 0
        if (-not $tem) { $tem = @(Get-AppxPackage -Name $a.Pacote -ErrorAction SilentlyContinue).Count -gt 0 }
        $okWinget = ($codigo -eq 0 -or $codigo -eq -1978335189 -or $codigo -eq -1978335135)
        if ($tem -and $okWinget) {
            Set-RhEstado "App_$($a.Pacote)" 'ok'
            Write-RhLog "  $($a.Nome): OK" 'Green'
        } elseif ($tem -and (Get-RhEstado "App_$($a.Pacote)_tentativas") -ge 2) {
            Set-RhEstado "App_$($a.Pacote)" 'ok'
            Write-RhLog "  $($a.Nome): instalado" 'Green'
        } else {
            $t = [int](Get-RhEstado "App_$($a.Pacote)_tentativas")
            Set-RhEstado "App_$($a.Pacote)_tentativas" ($t + 1)
            $tudo = $false
            Write-RhLog "  $($a.Nome): ainda não ficou pronto; tento de novo no próximo login." 'Yellow'
        }
    }
    return $tudo
}

Write-Host ''
Write-Host '  ===============================================' -ForegroundColor Cyan
Write-Host '   RhWinOS - preparando o PC para jogos' -ForegroundColor Cyan
Write-Host '   Pode usar o PC, mas não feche esta janela.' -ForegroundColor Cyan
Write-Host '  ===============================================' -ForegroundColor Cyan
Write-Host ''
Write-RhLog "Início (usuário $env:USERNAME)."

if (-not (Test-RhAdmin)) {
    Write-RhLog 'Esta conta não é administradora; o 1º boot precisa de administrador.' 'Red'
    $mutex.ReleaseMutex(); exit 1
}

# ---- 1. ajustes do usuario ----
Set-RhRegistro -Raiz 'HKCU'
# app Xbox nao abre sozinho no login (aplicativo de inicializacao inutil)
$null = & reg.exe add 'HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\Microsoft.GamingApp_8wekyb3d8bbwe\Xbox.App.Tasks.FullTrustComponent' /v State /t REG_DWORD /d 1 /f 2>&1
Write-RhLog 'Ajustes de jogo do usuário aplicados.'

if ((Get-RhEstado 'Concluido') -eq 1) {
    Write-RhLog 'Tudo já estava concluído.'
    $mutex.ReleaseMutex(); exit 0
}

# ---- 2. internet ----
if (-not (Test-RhInternet)) {
    Write-RhLog 'Sem internet. Conecte o Wi-Fi ou o cabo: vou esperar até 15 minutos.' 'Yellow'
    try { Start-Process 'ms-settings:network-wifi' } catch {}
    $limite = (Get-Date).AddMinutes(15)
    while ((Get-Date) -lt $limite -and -not (Test-RhInternet)) { Start-Sleep -Seconds 15 }
}
if (-not (Test-RhInternet)) {
    Write-RhLog 'Continua sem internet. Tento de novo no próximo login.' 'Yellow'
    $null = Show-RhAviso "Sem internet agora.`n`nO RhWinOS vai baixar o driver da placa de vídeo e o app Xbox automaticamente no próximo login com internet." 'RhWinOS' 48
    $mutex.ReleaseMutex(); exit 0
}
Write-RhLog 'Internet OK.' 'Green'

# ---- 3. placa de video ----
$gpuOk = $false
try { $gpuOk = Install-RhDriversGPU } catch { Write-RhLog "Erro nos drivers de vídeo: $($_.Exception.Message)" 'Red' }

# ---- 4. Xbox + Gaming Services ----
$xboxOk = $false
try { $xboxOk = Install-RhXbox } catch { Write-RhLog "Erro no app Xbox: $($_.Exception.Message)" 'Red' }
Set-RhRegistro -Raiz 'HKCU'

# ---- 5. energia (de novo, depois do driver) ----
try { Set-RhEnergia } catch {}

# ---- 6. limpeza ASUS/Acer ----
try { $null = Remove-RhAsusAcer } catch {}

if ($gpuOk -and $xboxOk) {
    Set-RhEstado 'Concluido' 1
    Set-RhEstado 'ConcluidoEm' (Get-Date -Format 's')
    Write-RhLog 'RhWinOS pronto!' 'Green'
    try { Disable-ScheduledTask -TaskPath '\RhWinOS\' -TaskName 'PrimeiroBoot' -ErrorAction Stop | Out-Null } catch {
        $null = & schtasks.exe /Change /TN '\RhWinOS\PrimeiroBoot' /DISABLE 2>&1
    }
    $r = Show-RhAviso "O RhWinOS terminou de preparar o PC (driver de vídeo, app Xbox e Gaming Services).`n`nReiniciar agora para concluir?`n`nDepois, abra 'Verificar RhWinOS' na área de trabalho." 'RhWinOS pronto' (4 + 64)
    $mutex.ReleaseMutex()
    if ($r -eq 6) { Restart-Computer -Force }
} else {
    Write-RhLog 'Faltou algo; tento de novo no próximo login.' 'Yellow'
    $mutex.ReleaseMutex()
}
exit 0
