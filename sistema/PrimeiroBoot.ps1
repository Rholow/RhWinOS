# =====================================================================
# RhWinOS - 1o boot (roda em todo login, elevado, ate concluir tudo)
#   1. ajustes do usuario (Modo de Jogo, DVR, VRR, animacoes, Modo Xbox...)
#   2. espera internet (se nao tiver, tenta no proximo login)
#   3. driver oficial da placa de video (Intel / AMD / NVIDIA)
#   4. componentes dos jogos (VC++, DirectX, .NET, XNA, OpenAL, Steam...)
#   5. Xbox, Gaming Services, Xbox Identity Provider, Game Bar (Store)
#   6. Winhance (+ RhWinOS.winhance), HelixSR, SCSKiller, NVIDIA App (onde suportar)
#   7. otimizacoes completas (VBS, Defender, tarefas, TRIM, WinSxS, reservado)
#   8. MinhasConfiguracoes (.zip no pendrive) restaurada
#   9. tela na taxa maxima, jogos na placa dedicada, Lossless pronto
#  10. energia de novo (90% / Alto desempenho), limpeza ASUS/Acer/Killer
#  11. ponto de restauracao "RhWinOS pronto (tudo configurado)"
# Enquanto roda, a tela fica acesa e o PC nao dorme.
# =====================================================================
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
. (Join-Path $RhRaiz 'Drivers-GPU.ps1')
. (Join-Path $RhRaiz 'Componentes.ps1')
. (Join-Path $RhRaiz 'Ajustes.ps1')
. (Join-Path $RhRaiz 'Sessao.ps1')
. (Join-Path $RhRaiz 'Importar.ps1')
Set-RhLog 'PrimeiroBoot.log'

$mutex = New-Object System.Threading.Mutex($false, 'Global\RhWinOS-PrimeiroBoot')
if (-not $mutex.WaitOne(0)) { exit 0 }

try { $Host.UI.RawUI.WindowTitle = 'RhWinOS - preparando o sistema (não feche)' } catch {}
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}

# tela acesa e PC acordado enquanto prepara (ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED)
try {
    Add-Type -Namespace RhWin -Name Energia -MemberDefinition '[DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);'
    $null = [RhWin.Energia]::SetThreadExecutionState([uint32]2147483651)
} catch {}

function Test-RhInternet {
    foreach ($u in @('http://www.msftconnecttest.com/connecttest.txt', 'https://www.microsoft.com/')) {
        try {
            $r = Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
            if ($r.StatusCode -ge 200 -and $r.StatusCode -lt 400) { return $true }
        } catch {}
    }
    return $false
}

function Exit-RhPrimeiroBoot([int]$Codigo = 0) {
    try { $null = [RhWin.Energia]::SetThreadExecutionState([uint32]2147483648) } catch {}
    try { $mutex.ReleaseMutex() } catch {}
    exit $Codigo
}

Write-Host ''
Write-Host '  ===============================================' -ForegroundColor Cyan
Write-Host '   RhWinOS - preparando o PC para jogos' -ForegroundColor Cyan
Write-Host '   Leva de 10 a 40 minutos. Pode usar o PC,' -ForegroundColor Cyan
Write-Host '   mas não feche esta janela.' -ForegroundColor Cyan
Write-Host '  ===============================================' -ForegroundColor Cyan
Write-Host ''
Write-RhLog "Início (usuário $env:USERNAME)."

if (-not (Test-RhAdmin)) {
    Write-RhLog 'Esta conta não é administradora; o 1º boot precisa de administrador.' 'Red'
    Exit-RhPrimeiroBoot 1
}

# ---- 1. ajustes do usuario ----
Set-RhRegistro -Raiz 'HKCU'
# app Xbox nao abre sozinho no login (aplicativo de inicializacao inutil)
$null = & reg.exe add 'HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\Microsoft.GamingApp_8wekyb3d8bbwe\Xbox.App.Tasks.FullTrustComponent' /v State /t REG_DWORD /d 1 /f 2>&1
Write-RhLog 'Ajustes de jogo do usuário aplicados.'

if ((Get-RhEstado 'Concluido') -eq 1) {
    Write-RhLog 'Tudo já estava concluído.'
    Exit-RhPrimeiroBoot 0
}

# backup MinhasConfiguracoes do pendrive: copia ja (o pendrive pode ser tirado durante o 1o boot)
try { Copy-RhMinhasConfiguracoesLocal } catch {}

# bateria fraca: pede o carregador (o 1o boot baixa e instala bastante coisa)
try {
    $bat = @(Get-CimInstance Win32_Battery -ErrorAction Stop)
    if ($bat.Count -gt 0 -and -not (Test-RhNaTomada) -and ($bat | Measure-Object EstimatedChargeRemaining -Average).Average -lt 30) {
        $null = Show-RhAviso "Bateria abaixo de 30%.`n`nLigue o carregador: o RhWinOS vai instalar drivers e apps agora." 'RhWinOS' 48
    }
} catch {}

# ---- 2. internet ----
if (-not (Test-RhInternet)) {
    Write-RhLog 'Sem internet. Conecte o Wi-Fi ou o cabo: vou esperar até 15 minutos.' 'Yellow'
    # Wi-Fi salvo no backup (MinhasConfiguracoes no pendrive) ajuda a conectar sozinho
    try {
        $z = @(Find-RhMinhasConfiguracoes)
        if ($z.Count -gt 0 -and (Get-RhEstado 'MinhasConfiguracoes') -ne 'ok') {
            if (Restore-RhMinhasConfiguracoes $z[0].FullName -SoWifi) { Start-Sleep -Seconds 20 }
        }
    } catch {}
    if (-not (Test-RhInternet)) { try { Start-Process 'ms-settings:network-wifi' } catch {} }
    $limite = (Get-Date).AddMinutes(15)
    while ((Get-Date) -lt $limite -and -not (Test-RhInternet)) { Start-Sleep -Seconds 15 }
}
if (-not (Test-RhInternet)) {
    Write-RhLog 'Continua sem internet. Tento de novo no próximo login.' 'Yellow'
    $null = Show-RhAviso "Sem internet agora.`n`nO RhWinOS vai baixar o driver da placa de vídeo, os componentes dos jogos e os apps automaticamente no próximo login com internet." 'RhWinOS' 48
    Exit-RhPrimeiroBoot 0
}
Write-RhLog 'Internet OK.' 'Green'

# ---- 3. placa de video ----
$gpuOk = $false
try { $gpuOk = Install-RhDriversGPU } catch { Write-RhLog "Erro nos drivers de vídeo: $($_.Exception.Message)" 'Red' }

# ---- 4. componentes dos jogos ----
$compOk = $false
try { $compOk = Install-RhComponentes } catch { Write-RhLog "Erro nos componentes: $($_.Exception.Message)" 'Red' }

# ---- 5. Store: Xbox + Gaming Services + Identity Provider + Game Bar ----
$lojaOk = $false
try { $lojaOk = Install-RhLoja } catch { Write-RhLog "Erro nos apps da Store: $($_.Exception.Message)" 'Red' }
Set-RhRegistro -Raiz 'HKCU'

# ---- 6. apps do kit ----
$appsOk = $false
try { $appsOk = Install-RhApps } catch { Write-RhLog "Erro nos apps: $($_.Exception.Message)" 'Red' }

# ---- 7. otimizacoes completas (uma vez; depois o Manter cuida) ----
if (-not (Get-RhEstado 'AjustesCompletosBuild')) {
    try { Invoke-RhAjustes -Completo } catch {}
} else { try { Invoke-RhAjustes } catch {} }

# ---- 8. suas configuracoes (MinhasConfiguracoes\*.zip no pendrive) ----
if ((Get-RhEstado 'MinhasConfiguracoes') -ne 'ok') {
    try {
        $z = @(Find-RhMinhasConfiguracoes)
        if ($z.Count -gt 0) { $null = Restore-RhMinhasConfiguracoes $z[0].FullName }
        else { Write-RhLog 'MinhasConfiguracoes: nenhum .zip encontrado (ok).' }
        Set-RhEstado 'MinhasConfiguracoes' 'ok'
    } catch {}
}

# ---- 9. tela, placa dedicada, Steam na bandeja, Lossless ----
try { $null = Invoke-RhSessao } catch {}

# ---- 10. energia (de novo, depois do driver) e limpeza ASUS/Acer/Killer ----
try { Set-RhEnergia } catch {}
try { $null = Remove-RhAsusAcer } catch {}
try { $null = Remove-RhKiller } catch {}

if ($gpuOk -and $lojaOk -and $compOk -and $appsOk) {
    # ---- 11. ponto de restauracao ----
    $null = New-RhPontoRestauracao 'RhWinOS pronto (tudo configurado)'
    Set-RhEstado 'Concluido' 1
    Set-RhEstado 'ConcluidoEm' (Get-Date -Format 's')
    Write-RhLog 'RhWinOS pronto!' 'Green'
    try { Disable-ScheduledTask -TaskPath '\RhWinOS\' -TaskName 'PrimeiroBoot' -ErrorAction Stop | Out-Null } catch {
        $null = & schtasks.exe /Change /TN '\RhWinOS\PrimeiroBoot' /DISABLE 2>&1
    }
    $falhas = @()
    foreach ($k in @(Get-ItemProperty -Path $RhEstado -ErrorAction SilentlyContinue).PSObject.Properties) {
        if ("$($k.Value)" -eq 'falhou') { $falhas += ($k.Name -replace '^(Comp|App|Kit)_', '') }
    }
    $extra = ''
    if ($falhas.Count -gt 0) { $extra = "`n`nNão deu para instalar: $($falhas -join ', '). Use 'Instalar o que faltou' na pasta 'RhWinOS - Ajustes'." }
    $r = Show-RhAviso ("O RhWinOS terminou de preparar o PC (driver de vídeo, componentes dos jogos, Xbox e apps).{0}`n`nReiniciar agora para concluir?`n`nDepois, abra 'Verificar RhWinOS' na área de trabalho." -f $extra) 'RhWinOS pronto' (4 + 64)
    try { $null = [RhWin.Energia]::SetThreadExecutionState([uint32]2147483648) } catch {}
    try { $mutex.ReleaseMutex() } catch {}
    if ($r -eq 6) { Restart-Computer -Force }
} else {
    Write-RhLog ("Faltou algo (vídeo={0}, componentes={1}, Store={2}, apps={3}); tento de novo no próximo login." -f $gpuOk, $compOk, $lojaOk, $appsOk) 'Yellow'
    Exit-RhPrimeiroBoot 0
}
exit 0
