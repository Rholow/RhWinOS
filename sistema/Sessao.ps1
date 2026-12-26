# =====================================================================
# RhWinOS - manutencao a cada login (sem janela, 2 min depois de entrar)
#   - ajustes do usuario (Modo de Jogo, DVR, VRR, animacoes, tela cheia sem bordas)
#   - tela na maior taxa de atualizacao
#   - jogos novos na placa dedicada (so quando o PC tem duas placas)
#   - tira o "desabilitar otimizacoes de tela cheia" de jogos novos
#   - Steam escondida na bandeja, Defender sem escanear jogos novos
#   - OneDrive desinstalado (uma vez por usuario e de novo depois de atualizacao grande;
#     se o usuario instalar de novo por conta propria, fica)
#   - Lossless Scaling: configuracao pronta com alvo = Hz da tela e
#     instalacao em 1 clique pela Steam depois do login nela
# Desligar: apagar a tarefa \RhWinOS\Sessao.
# =====================================================================
if ($MyInvocation.InvocationName -ne '.') {
    $ErrorActionPreference = 'Continue'
    . (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
}

function Get-RhPastaLossless {
    foreach ($d in (Get-RhPastasJogos)) {
        $p = Join-Path $d 'Lossless Scaling'
        if (Test-Path (Join-Path $p 'LosslessScaling.exe')) { return $p }
    }
    return $null
}

function Set-RhLossless([int]$Hz) {
    if ($Hz -lt 30) { $Hz = 60 }
    $modelo = Join-Path $RhRaiz 'LosslessScaling-Settings.xml'
    $pasta = Join-Path $env:LOCALAPPDATA 'Lossless Scaling'
    $dest = Join-Path $pasta 'Settings.xml'
    if (-not (Test-Path $modelo)) { return }
    $ultimo = [int](Get-RhEstadoUsuario 'LosslessAlvo')
    if (-not (Test-Path $dest)) {
        New-Item -ItemType Directory -Path $pasta -Force | Out-Null
        $xml = (Get-Content $modelo -Raw -Encoding UTF8).Replace('{HZ}', [string]$Hz)
        [IO.File]::WriteAllText($dest, $xml, (New-Object Text.UTF8Encoding($true)))
        Set-RhEstadoUsuario 'LosslessAlvo' $Hz
        Write-RhLog "Lossless Scaling: configuração pronta (LSFG 3 adaptativo, alvo $Hz FPS)."
    } elseif ($ultimo -gt 0 -and $ultimo -ne $Hz) {
        # so troca o alvo se continua o que o RhWinOS gravou (nao desfaz ajuste do usuario)
        $txt = Get-Content $dest -Raw -Encoding UTF8
        $velho = "<LSFG3Target>$ultimo</LSFG3Target>"
        if ($txt.Contains($velho)) {
            $txt = $txt.Replace($velho, "<LSFG3Target>$Hz</LSFG3Target>")
            [IO.File]::WriteAllText($dest, $txt, (New-Object Text.UTF8Encoding($true)))
            Set-RhEstadoUsuario 'LosslessAlvo' $Hz
            Write-RhLog "Lossless Scaling: alvo ajustado para $Hz FPS."
        }
    }
    # instalacao em 1 clique: so depois do login na Steam e uma vez so
    if (Get-RhPastaLossless) { return }
    if ((Get-RhEstadoUsuario 'LosslessPedido') -eq 1) { return }
    $logado = 0
    try { $logado = [int](Get-ItemProperty 'HKCU:\Software\Valve\Steam\ActiveProcess' -Name ActiveUser -ErrorAction Stop).ActiveUser } catch {}
    if ($logado -gt 0) {
        try {
            Start-Process "steam://install/$($RhCfg.LosslessAppId)"
            Set-RhEstadoUsuario 'LosslessPedido' 1
            Write-RhLog 'Lossless Scaling: abri a instalação na Steam (1 clique).'
        } catch {}
    }
}

function Invoke-RhSessao {
    Set-RhRegistro -Raiz 'HKCU'
    $null = & reg.exe add 'HKCU\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\Microsoft.GamingApp_8wekyb3d8bbwe\Xbox.App.Tasks.FullTrustComponent' /v State /t REG_DWORD /d 1 /f 2>&1
    $hz = 0
    try { $hz = Set-RhTaxaMaxima } catch {}
    try { $null = Set-RhJogosNaDedicada } catch {}
    try { $null = Clear-RhFsoOptOut } catch {}
    try {
        $exe = Join-Path (Get-RhPastaSteam) 'steam.exe'
        if (Test-Path $exe) { $null = & reg.exe add 'HKCU\Software\Microsoft\Windows\CurrentVersion\Run' /v Steam /t REG_SZ /d "`"$exe`" -silent" /f 2>&1 }
    } catch {}
    if (Test-RhAdmin) { try { Set-RhDefenderJogos } catch {} }
    try {
        $build = ''
        try { $build = [string](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop).CurrentBuild } catch {}
        if ([string](Get-RhEstadoUsuario 'OneDriveConferido') -ne $build) {
            if (Remove-RhOneDrive) { Set-RhEstadoUsuario 'OneDriveConferido' $build }
        }
    } catch {}
    try { Set-RhLossless $hz } catch {}
    return $hz
}

if ($MyInvocation.InvocationName -ne '.') {
    Set-RhLog 'Sessao.log'
    try {
        if ((Test-Path $script:RhArquivoLog) -and (Get-Item $script:RhArquivoLog).Length -gt 1MB) {
            Set-Content -Path $script:RhArquivoLog -Value (Get-Content $script:RhArquivoLog -Tail 2000) -Encoding UTF8
        }
    } catch {}
    Write-RhLog "--- login de $env:USERNAME ---"
    $hz = Invoke-RhSessao
    Write-RhLog "--- fim (tela $hz Hz) ---"
}
