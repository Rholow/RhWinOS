# =====================================================================
# RhWinOS - Importar minhas configuracoes
#   sem parametro : atalho (escolhe o .zip)
#   -Arquivo x    : restaura esse .zip
#   -PrimeiroBoot : procura o .zip sozinho (pasta MinhasConfiguracoes do pendrive
#                   ou C:\RhWinOS\MinhasConfiguracoes) e restaura uma vez so
# Aceita tambem os .zip do kit AllyOS (AllyOS-MinhasConfiguracoes*.zip).
# =====================================================================
param([string]$Arquivo = '', [switch]$PrimeiroBoot)
if ($MyInvocation.InvocationName -ne '.') {
    $ErrorActionPreference = 'Continue'
    . (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
}

function Find-RhMinhasConfiguracoes {
    $achados = @()
    $locais = @(Join-Path $RhRaiz 'MinhasConfiguracoes')
    foreach ($d in @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Root -match '^[A-Z]:\\$' })) {
        $locais += Join-Path $d.Root 'MinhasConfiguracoes'
    }
    foreach ($l in $locais) {
        if (-not (Test-Path -LiteralPath $l)) { continue }
        $achados += @(Get-ChildItem -LiteralPath $l -Filter '*.zip' -File -ErrorAction SilentlyContinue |
                      Where-Object { $_.Name -match '(?i)(RhWinOS|AllyOS)-MinhasConfiguracoes' })
    }
    return @($achados | Sort-Object LastWriteTime -Descending | Select-Object -First 1)
}

# Copia o .zip mais novo do pendrive para C:\RhWinOS\MinhasConfiguracoes (so o dono e o sistema leem).
# Roda na instalacao (specialize) e no comeco do 1o boot: o pendrive ainda esta no PC.
function Copy-RhMinhasConfiguracoesLocal {
    $local = Join-Path $RhRaiz 'MinhasConfiguracoes'
    if ((Get-RhEstado 'MinhasConfiguracoes') -eq 'ok') { return }
    $z = @(Find-RhMinhasConfiguracoes | Where-Object { -not $_.FullName.StartsWith($local, [StringComparison]::OrdinalIgnoreCase) })
    if ($z.Count -eq 0) { return }
    if (-not (Test-Path $local)) {
        New-Item -ItemType Directory -Path $local -Force | Out-Null
        # tem senha do Wi-Fi: tira a heranca (Usuarios nao leem), fica Administradores + SYSTEM
        $null = & icacls.exe $local /inheritance:r /grant:r '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' 2>&1
    }
    Copy-Item -LiteralPath $z[0].FullName -Destination (Join-Path $local $z[0].Name) -Force
    Write-RhLog "MinhasConfiguracoes: copiei $($z[0].Name) do pendrive."
}

# .reg so de chaves permitidas (placa por jogo, tema): nada de mexer no sistema
function Import-RhRegSeguro([string]$Reg) {
    $txt = Get-Content -LiteralPath $Reg -Raw -ErrorAction SilentlyContinue
    if (-not $txt) { return $false }
    $permitidas = '(?i)^\[-?HKEY_CURRENT_USER\\(Software\\Microsoft\\DirectX\\UserGpuPreferences|Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize|Software\\Microsoft\\Windows\\DWM)\]?'
    foreach ($linha in ($txt -split "`r?`n")) {
        if ($linha -match '^\[' -and $linha -notmatch $permitidas) { Write-RhLog "  .reg ignorado (chave não permitida): $linha" 'Yellow'; return $false }
    }
    $null = & reg.exe import $Reg 2>&1
    return ($LASTEXITCODE -eq 0)
}

function Restore-RhMinhasConfiguracoes([string]$Zip, [switch]$SoWifi) {
    Write-RhLog "Restaurando suas configurações de $Zip" 'Cyan'
    $tmp = Join-Path $env:TEMP ('RhWinOS-import-' + [guid]::NewGuid().ToString('N'))
    try { Expand-Archive -LiteralPath $Zip -DestinationPath $tmp -Force -ErrorAction Stop } catch {
        Write-RhLog "  .zip inválido: $($_.Exception.Message)" 'Red'; return $false
    }
    $arqs = @(Get-ChildItem -LiteralPath $tmp -Recurse -File -ErrorAction SilentlyContinue)

    # Wi-Fi (qualquer XML de perfil WLAN)
    $n = 0
    foreach ($x in @($arqs | Where-Object { $_.Extension -eq '.xml' })) {
        $c = Get-Content -LiteralPath $x.FullName -Raw -ErrorAction SilentlyContinue
        if ($c -and $c -match '<WLANProfile') {
            $null = & netsh.exe wlan add profile "filename=$($x.FullName)" user=all 2>&1
            if ($LASTEXITCODE -eq 0) { $n++ }
        }
    }
    if ($n -gt 0) { Write-RhLog "  Wi-Fi: $n rede(s)" }
    if ($SoWifi) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue; return ($n -gt 0) }

    # Lossless Scaling (Settings.xml dentro de uma pasta "lossless")
    $ls = @($arqs | Where-Object { $_.Name -eq 'Settings.xml' -and $_.FullName -match '(?i)lossless' } | Select-Object -First 1)
    if ($ls.Count -gt 0) {
        $dest = Join-Path $env:LOCALAPPDATA 'Lossless Scaling'
        New-Item -ItemType Directory -Path $dest -Force | Out-Null
        Copy-Item -LiteralPath $ls[0].FullName (Join-Path $dest 'Settings.xml') -Force
        Set-RhEstadoUsuario 'LosslessAlvo' 0   # configuracao do usuario: o RhWinOS nao troca mais o alvo
        Write-RhLog '  Lossless Scaling: configuração e perfis restaurados'
    }

    # placa por jogo e tema (.reg)
    foreach ($r in @($arqs | Where-Object { $_.Extension -eq '.reg' })) {
        if (Import-RhRegSeguro $r.FullName) { Write-RhLog "  registro: $($r.Name)" }
    }

    # papel de parede
    $wp = @($arqs | Where-Object { $_.BaseName -match '(?i)papel|wallpaper' -and $_.Extension -match '(?i)\.(jpg|jpeg|png|bmp)$' } | Select-Object -First 1)
    if ($wp.Count -gt 0) {
        $pasta = Join-Path ([Environment]::GetFolderPath('MyPictures')) 'RhWinOS'
        New-Item -ItemType Directory -Path $pasta -Force | Out-Null
        $dest = Join-Path $pasta $wp[0].Name
        Copy-Item -LiteralPath $wp[0].FullName $dest -Force
        try {
            if (-not ('RhPapel' -as [type])) {
                Add-Type -TypeDefinition 'using System.Runtime.InteropServices; public static class RhPapel { [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int SystemParametersInfoW(int a, int b, string c, int d); }'
            }
            $null = [RhPapel]::SystemParametersInfoW(20, 0, $dest, 3)
            Write-RhLog '  papel de parede restaurado'
        } catch {}
    }

    # apps (winget export) - por ultimo, demora
    $js = @($arqs | Where-Object { $_.Extension -eq '.json' } | Where-Object {
        try { $j = Get-Content -LiteralPath $_.FullName -Raw | ConvertFrom-Json; [bool]$j.Sources } catch { $false }
    } | Select-Object -First 1)
    if ($js.Count -gt 0) {
        $wg = Get-RhWinget -Tentativas 8
        if ($wg) {
            Write-RhLog '  Apps: reinstalando os seus apps pela winget (pode demorar)...'
            & $wg import -i $js[0].FullName --ignore-unavailable --ignore-versions --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
            Write-RhLog "  Apps: winget import terminou com código $LASTEXITCODE"
        }
    }
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    # a copia local (com senhas do Wi-Fi) nao fica no PC depois de restaurada
    $local = Join-Path $RhRaiz 'MinhasConfiguracoes'
    if ($Zip.StartsWith($local, [StringComparison]::OrdinalIgnoreCase)) { Remove-Item -LiteralPath $Zip -Force -ErrorAction SilentlyContinue }
    return $true
}

if ($MyInvocation.InvocationName -ne '.') {
    if ($PrimeiroBoot) {
        Set-RhLog 'PrimeiroBoot.log'
        if ((Get-RhEstado 'MinhasConfiguracoes') -eq 'ok') { exit 0 }
        $z = @(Find-RhMinhasConfiguracoes)
        if ($z.Count -gt 0) { $null = Restore-RhMinhasConfiguracoes $z[0].FullName; Set-RhEstado 'MinhasConfiguracoes' 'ok' }
        exit 0
    }
    Assert-RhElevado $PSCommandPath $(if ($Arquivo) { "-Arquivo `"$Arquivo`"" } else { '' })
    Set-RhLog 'Importar.log'
    if (-not $Arquivo) {
        try {
            Add-Type -AssemblyName System.Windows.Forms
            $dlg = New-Object System.Windows.Forms.OpenFileDialog
            $dlg.Title = 'RhWinOS - escolha o backup (.zip) das suas configurações'
            $dlg.Filter = 'Backup do RhWinOS/AllyOS (*.zip)|*.zip'
            $dlg.InitialDirectory = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'RhWinOS-Backup'
            if ($dlg.ShowDialog() -eq 'OK') { $Arquivo = $dlg.FileName }
        } catch {}
    }
    if (-not $Arquivo) { exit 0 }
    $ok = Restore-RhMinhasConfiguracoes $Arquivo
    $null = Show-RhAviso $(if ($ok) { 'Configurações restauradas. Reinicie o PC para o tema e a placa por jogo valerem em tudo.' } else { 'Não consegui restaurar (veja C:\RhWinOS\logs\Importar.log).' }) 'RhWinOS' 64
    exit 0
}
