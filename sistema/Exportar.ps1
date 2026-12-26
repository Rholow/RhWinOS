# =====================================================================
# RhWinOS - Exportar minhas configuracoes (atalho na pasta "RhWinOS - Ajustes")
# Gera Documentos\RhWinOS-Backup\RhWinOS-MinhasConfiguracoes_<data>.zip com:
#   redes Wi-Fi (com senha), Lossless Scaling (com perfis por jogo), lista dos
#   apps instalados (winget), placa de video por jogo, tema e papel de parede.
# Logins, jogos, saves e drivers NAO vao.
# Para a proxima instalacao: copie o .zip para a pasta MinhasConfiguracoes do
# pendrive (raiz do pendrive). O 1o boot restaura sozinho.
# ATENCAO: o .zip tem as senhas do Wi-Fi em texto puro. Nao compartilhe.
# =====================================================================
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
Assert-RhElevado $PSCommandPath
Set-RhLog 'Exportar.log'
try { $Host.UI.RawUI.WindowTitle = 'RhWinOS - exportando suas configurações' } catch {}

$tmp = Join-Path $env:TEMP ('RhWinOS-export-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp -Force | Out-Null
foreach ($d in @('wifi', 'lossless', 'apps', 'gpu', 'tema')) { New-Item -ItemType Directory -Path (Join-Path $tmp $d) -Force | Out-Null }

# Wi-Fi
$null = & netsh.exe wlan export profile key=clear "folder=$(Join-Path $tmp 'wifi')" 2>&1
Write-RhLog ("Wi-Fi: {0} rede(s)" -f @(Get-ChildItem (Join-Path $tmp 'wifi') -Filter '*.xml').Count)

# Lossless Scaling
$ls = Join-Path $env:LOCALAPPDATA 'Lossless Scaling\Settings.xml'
if (Test-Path $ls) { Copy-Item $ls (Join-Path $tmp 'lossless\Settings.xml') -Force; Write-RhLog 'Lossless Scaling: ok' }

# apps instalados (winget export)
$wg = Get-RhWinget -Tentativas 4
if ($wg) {
    $null = & $wg export -o (Join-Path $tmp 'apps\winget.json') --accept-source-agreements --disable-interactivity 2>&1
    Write-RhLog "Apps (winget): código $LASTEXITCODE"
}

# placa de video por jogo
$null = & reg.exe export 'HKCU\Software\Microsoft\DirectX\UserGpuPreferences' (Join-Path $tmp 'gpu\UserGpuPreferences.reg') /y 2>&1

# tema e papel de parede
$null = & reg.exe export 'HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' (Join-Path $tmp 'tema\Personalize.reg') /y 2>&1
$null = & reg.exe export 'HKCU\Software\Microsoft\Windows\DWM' (Join-Path $tmp 'tema\DWM.reg') /y 2>&1
try {
    $wp = (Get-ItemProperty 'HKCU:\Control Panel\Desktop' -Name WallPaper -ErrorAction Stop).WallPaper
    $origem = $wp
    if (-not $origem -or -not (Test-Path $origem)) { $origem = Join-Path $env:APPDATA 'Microsoft\Windows\Themes\TranscodedWallpaper' }
    if (Test-Path $origem) {
        $ext = [IO.Path]::GetExtension($wp); if (-not $ext) { $ext = '.jpg' }
        Copy-Item $origem (Join-Path $tmp "tema\papel-de-parede$ext") -Force
    }
} catch {}

Set-Content -Path (Join-Path $tmp 'LEIA-ME.txt') -Encoding UTF8 -Value @(
    "RhWinOS - minhas configurações ($(Get-Date -Format 'dd/MM/yyyy HH:mm'), PC $env:COMPUTERNAME)"
    ''
    'Para a próxima instalação: copie este .zip para a pasta MinhasConfiguracoes do pendrive.'
    'O 1º boot do RhWinOS restaura sozinho (Wi-Fi, Lossless, apps, placa por jogo, tema).'
    ''
    'ATENÇÃO: contém as senhas do Wi-Fi em texto puro. Não compartilhe este arquivo.'
)

$destPasta = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'RhWinOS-Backup'
New-Item -ItemType Directory -Path $destPasta -Force | Out-Null
$zip = Join-Path $destPasta ("RhWinOS-MinhasConfiguracoes_{0}.zip" -f (Get-Date -Format 'yyyyMMdd-HHmm'))
try {
    Compress-Archive -Path (Join-Path $tmp '*') -DestinationPath $zip -Force -ErrorAction Stop
    Write-RhLog "Backup: $zip" 'Green'
    $null = Show-RhAviso "Backup criado:`n$zip`n`nPara a próxima instalação, copie o .zip para a pasta MinhasConfiguracoes do pendrive.`n`nATENÇÃO: tem as senhas do Wi-Fi. Não compartilhe." 'RhWinOS' 64
    Start-Process explorer.exe "/select,`"$zip`""
} catch {
    Write-RhLog "Falha ao criar o .zip: $($_.Exception.Message)" 'Red'
    $null = Show-RhAviso 'Não consegui criar o backup (veja C:\RhWinOS\logs\Exportar.log).' 'RhWinOS' 48
}
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
exit 0
