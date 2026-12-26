# =====================================================================
# RhWinOS - ajustes de desempenho do kit AllyOS (adaptado a PC generico)
# Funcoes carregadas com ". Ajustes.ps1" (precisa do Comum.ps1).
# Roda como SYSTEM ou administrador.
#   Invoke-RhAjustes            -> leves (a cada inicializacao)
#   Invoke-RhAjustes -Completo  -> + armazenamento reservado e WinSxS
#                                  (1o boot e depois de atualizacao grande)
# =====================================================================

function Disable-RhTarefasFundo {
    $n = 0
    foreach ($t in $RhCfg.TarefasDesligar) {
        $pasta = (Split-Path -Parent $t).TrimEnd('\') + '\'
        $nome = Split-Path -Leaf $t
        $tk = $null
        try { $tk = Get-ScheduledTask -TaskPath $pasta -TaskName $nome -ErrorAction Stop } catch {}
        if (-not $tk) { continue }
        if ($tk.State -eq 'Disabled') { $n++; continue }
        try { Disable-ScheduledTask -TaskPath $pasta -TaskName $nome -ErrorAction Stop | Out-Null; $n++ } catch {
            $null = & schtasks.exe /Change /TN $t /DISABLE 2>&1
            if ($LASTEXITCODE -eq 0) { $n++ }
        }
    }
    Write-RhLog "Tarefas de fundo desligadas: $n de $($RhCfg.TarefasDesligar.Count) (as que existem nesta versão)."
}

function Set-RhTrim {
    $null = & fsutil.exe behavior set DisableDeleteNotify NTFS 0 2>&1
    $null = & fsutil.exe behavior set DisableDeleteNotify ReFS 0 2>&1
}

function Set-RhArmazenamentoReservado {
    try {
        $st = Get-WindowsReservedStorageState -ErrorAction Stop
        if ("$($st.ReservedStorageState)" -match 'Disabled') { return }
    } catch {}
    $null = & dism.exe /Online /Set-ReservedStorageState /State:Disabled /Quiet 2>&1
    Write-RhLog "Armazenamento reservado: desligado (DISM $LASTEXITCODE)."
}

function Invoke-RhLimpezaWinSxS {
    Write-RhLog 'Limpando o WinSxS (componentes antigos do Windows)... pode levar alguns minutos.'
    $c = Invoke-RhComTempo -Arquivo 'dism.exe' -Argumentos '/Online /Cleanup-Image /StartComponentCleanup /Quiet' -Minutos 60
    Write-RhLog "WinSxS: DISM terminou com código $c."
}

function Invoke-RhAjustes {
    param([switch]$Completo)
    try { Disable-RhTarefasFundo } catch {}
    try { Set-RhTrim } catch {}
    try { Set-RhDefenderJogos } catch {}
    try { $null = Clear-RhFsoOptOut } catch {}
    try { $null = Remove-RhKiller } catch {}
    if ($Completo) {
        try { Set-RhArmazenamentoReservado } catch {}
        try { Invoke-RhLimpezaWinSxS } catch {}
        Set-RhEstado 'AjustesCompletosBuild' ([string](Get-RhBuildWindows))
    }
}

# Versao do Windows (para reaplicar tudo depois de uma atualizacao grande, ex.: 25H2 -> 26H2)
function Get-RhBuildWindows {
    try { return [string](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion' -ErrorAction Stop).CurrentBuild } catch { return '' }
}

function Test-RhAtualizacaoGrande {
    $antes = Get-RhEstado 'AjustesCompletosBuild'
    if (-not $antes) { return $false }
    return ([string]$antes -ne (Get-RhBuildWindows))
}
