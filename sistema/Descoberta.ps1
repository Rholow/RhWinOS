# =====================================================================
# RhWinOS - modo descoberta (atalhos "Descoberta 1 - ANTES" e "Descoberta 2 - DEPOIS")
#   1. clique em ANTES
#   2. faca os ajustes na mao (Configuracoes, painel da placa, etc.)
#   3. clique em DEPOIS: abre um relatorio com tudo que mudou
#      (registro de jogo/tela/privacidade/energia, servicos, plano de energia)
# Mande o relatorio para a proxima ISO ja vir com esses ajustes. So le, nao muda nada.
# =====================================================================
param([switch]$Antes, [switch]$Depois)
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
$par = if ($Antes) { '-Antes' } elseif ($Depois) { '-Depois' } else { '' }
Assert-RhElevado $PSCommandPath $par
Set-RhLog 'Descoberta.log'

$base = Join-Path $RhRaiz 'descoberta'
$chaves = @(
    'HKCU\Control Panel\Desktop'
    'HKCU\Control Panel\Mouse'
    'HKCU\Software\Microsoft\GameBar'
    'HKCU\System\GameConfigStore'
    'HKCU\Software\Microsoft\DirectX'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\PushNotifications'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Search'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\SearchSettings'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Privacy'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\GamingConfiguration'
    'HKCU\Software\Microsoft\Windows\CurrentVersion\Run'
    'HKCU\Software\Policies'
    'HKLM\SOFTWARE\Policies'
    'HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers'
    'HKLM\SYSTEM\CurrentControlSet\Control\Power'
    'HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Power'
    'HKLM\SYSTEM\CurrentControlSet\Control\DeviceGuard'
    'HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl'
    'HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Run'
)

function Save-RhFoto([string]$Pasta) {
    if (Test-Path $Pasta) { Remove-Item $Pasta -Recurse -Force -ErrorAction SilentlyContinue }
    New-Item -ItemType Directory -Path $Pasta -Force | Out-Null
    $i = 0
    foreach ($k in $chaves) {
        $i++
        $arq = Join-Path $Pasta ('{0:D2}.reg' -f $i)
        $null = & reg.exe export $k $arq /y 2>&1
    }
    Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { '{0} = {1}' -f $_.Name, $_.StartMode } |
        Set-Content -Path (Join-Path $Pasta 'servicos.txt') -Encoding UTF8
    (& powercfg.exe /query) | Set-Content -Path (Join-Path $Pasta 'energia.txt') -Encoding UTF8
    Get-ScheduledTask -ErrorAction SilentlyContinue | Sort-Object TaskPath, TaskName | ForEach-Object { '{0}{1} = {2}' -f $_.TaskPath, $_.TaskName, $_.State } |
        Set-Content -Path (Join-Path $Pasta 'tarefas.txt') -Encoding UTF8
    $t = Get-RhTaxaTela
    "Tela: $($t.Atual) Hz (máxima $($t.Maxima) Hz)" | Set-Content -Path (Join-Path $Pasta 'tela.txt') -Encoding UTF8
}

if ($Antes) {
    Save-RhFoto (Join-Path $base 'antes')
    Write-RhLog 'Descoberta: foto ANTES salva.'
    $null = Show-RhAviso "Foto ANTES salva.`n`nAgora faça os ajustes na mão. Quando terminar, clique em 'Descoberta 2 - DEPOIS'." 'RhWinOS - Descoberta' 64
    exit 0
}

if ($Depois) {
    $antes = Join-Path $base 'antes'
    if (-not (Test-Path $antes)) { $null = Show-RhAviso "Clique primeiro em 'Descoberta 1 - ANTES'." 'RhWinOS - Descoberta' 48; exit 0 }
    $depois = Join-Path $base 'depois'
    Save-RhFoto $depois
    $rel = New-Object Collections.Generic.List[string]
    $rel.Add("RhWinOS - Descoberta ($(Get-Date -Format 'dd/MM/yyyy HH:mm'), PC $env:COMPUTERNAME)")
    $rel.Add('Linhas com "+" = valor novo/depois; "-" = como estava antes.')
    foreach ($a in @(Get-ChildItem $antes -File | Sort-Object Name)) {
        $d = Join-Path $depois $a.Name
        if (-not (Test-Path $d)) { continue }
        $la = @(Get-Content $a.FullName -ErrorAction SilentlyContinue)
        $ld = @(Get-Content $d -ErrorAction SilentlyContinue)
        $dif = @(Compare-Object -ReferenceObject $la -DifferenceObject $ld -ErrorAction SilentlyContinue)
        if ($dif.Count -eq 0) { continue }
        # contexto: a chave [..] de cada valor que mudou
        $rotulo = $a.Name
        if ($a.Extension -eq '.reg') { $idx = [int]$a.BaseName - 1; if ($idx -ge 0 -and $idx -lt $chaves.Count) { $rotulo = $chaves[$idx] } }
        $rel.Add('')
        $rel.Add("== $rotulo ==")
        foreach ($x in $dif) {
            $sinal = if ($x.SideIndicator -eq '=>') { '+' } else { '-' }
            $linha = [string]$x.InputObject
            if ($a.Extension -eq '.reg' -and $linha -notmatch '^\[') {
                $lista = if ($sinal -eq '+') { $ld } else { $la }
                $pos = [Array]::IndexOf($lista, $linha)
                for ($j = $pos; $j -ge 0; $j--) { if ($lista[$j] -match '^\[') { $linha = "$($lista[$j]) $linha"; break } }
            }
            $rel.Add("  $sinal $linha")
        }
    }
    if ($rel.Count -le 2) { $rel.Add(''); $rel.Add('Nada mudou entre ANTES e DEPOIS.') }
    $saida = Join-Path ([Environment]::GetFolderPath('MyDocuments')) ("RhWinOS-Descoberta_{0}.txt" -f (Get-Date -Format 'yyyyMMdd-HHmm'))
    [IO.File]::WriteAllLines($saida, $rel, (New-Object Text.UTF8Encoding($true)))
    Write-RhLog "Descoberta: relatório $saida"
    Start-Process notepad.exe "`"$saida`""
    exit 0
}
