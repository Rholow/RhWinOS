# =====================================================================
# RhWinOS - ajustes de desempenho do kit AllyOS (adaptado a PC generico)
# Funcoes carregadas com ". Ajustes.ps1" (precisa do Comum.ps1).
# Inclui o Optimize.ps1 do kit: fsutil, svchost, hypervisor, Recall, BitLocker.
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

# ---- Optimize do kit: sistema de arquivos (sem "ultimo acesso", sem nomes curtos 8.3, TRIM) ----
function Set-RhSistemaArquivos {
    $null = & fsutil.exe behavior set disablelastaccess 1 2>&1
    $null = & fsutil.exe 8dot3name set 1 2>&1
}

# ---- Optimize do kit: svchost agrupado conforme a RAM (menos processos svchost) ----
function Set-RhSvcHostSplit {
    try {
        $kb = [uint64]((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1KB)
        if ($kb -le 0 -or $kb -gt [uint32]::MaxValue) { return }
        $atual = $null
        try { $atual = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control' -Name SvcHostSplitThresholdInKB -ErrorAction Stop).SvcHostSplitThresholdInKB } catch {}
        if ($null -ne $atual -and ([int64]$atual -band [int64]4294967295) -eq [int64]$kb) { return }
        $null = & reg.exe add 'HKLM\SYSTEM\CurrentControlSet\Control' /v SvcHostSplitThresholdInKB /t REG_DWORD /d $kb /f 2>&1
        Write-RhLog "svchost: SvcHostSplitThresholdInKB = $kb (RAM total)."
    } catch {}
}

# ---- Optimize do kit: hypervisor desligado na inicializacao ----
# So se nada precisar dele (WSL 2 / Plataforma de Maquina Virtual, Hyper-V, Area Restrita, emuladores).
function Get-RhRecursosHypervisor {
    $nomes = @('VirtualMachinePlatform', 'Microsoft-Hyper-V-Hypervisor', 'HypervisorPlatform', 'Containers-DisposableClientVM')
    $ligados = @()
    foreach ($n in $nomes) {
        try {
            $f = Get-CimInstance -ClassName Win32_OptionalFeature -Filter "Name='$n'" -ErrorAction Stop
            if ($f -and $f.InstallState -eq 1) { $ligados += $n }
        } catch {}
    }
    return $ligados
}

function Set-RhSemHypervisor {
    $ligados = @(Get-RhRecursosHypervisor)
    if ($ligados.Count -gt 0) {
        Write-RhLog ("Hypervisor fica ligado: {0} está ativado." -f ($ligados -join ', '))
        return
    }
    $bcd = (& bcdedit.exe /enum '{current}' 2>&1) -join "`n"
    if ($bcd -notmatch '(?im)^hypervisorlaunchtype\s+Off') { $null = & bcdedit.exe /set '{current}' hypervisorlaunchtype off 2>&1; Write-RhLog 'Hypervisor: desligado na inicialização (vale depois de reiniciar).' }
    if ($bcd -notmatch '(?im)^vsmlaunchtype\s+Off') { $null = & bcdedit.exe /set '{current}' vsmlaunchtype off 2>&1 }
}

# ---- Optimize do kit: Recall removido ----
function Remove-RhRecall {
    try {
        $f = Get-WindowsOptionalFeature -Online -FeatureName 'Recall' -ErrorAction Stop
        if (-not $f -or "$($f.State)" -match 'DisabledWithPayloadRemoved') { return }
        Disable-WindowsOptionalFeature -Online -FeatureName 'Recall' -Remove -NoRestart -ErrorAction Stop | Out-Null
        Write-RhLog 'Recall: removido.'
    } catch {}
}

# ---- Optimize do kit: BitLocker desligado no disco do Windows (uma vez, no 1o boot) ----
# Se o Rholow ligar o BitLocker depois, por conta propria, o RhWinOS nao desliga de novo.
function Disable-RhBitLockerSistema {
    if ((Get-RhEstado 'BitLockerConferido') -eq 1) { return }
    try {
        $v = Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftVolumeEncryption' -ClassName Win32_EncryptableVolume -Filter "DriveLetter='$env:SystemDrive'" -ErrorAction Stop
        if ($v -and ($v.ConversionStatus -in @(1, 2) -or $v.ProtectionStatus -eq 1)) {
            Write-RhLog 'BitLocker ligado no disco do Windows: desligando (descriptografa em segundo plano).' 'Yellow'
            try { Disable-BitLocker -MountPoint $env:SystemDrive -ErrorAction Stop | Out-Null } catch {
                $null = & manage-bde.exe -off $env:SystemDrive 2>&1
            }
        }
    } catch {}
    Set-RhEstado 'BitLockerConferido' 1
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
    try { Set-RhSistemaArquivos } catch {}
    try { Set-RhSvcHostSplit } catch {}
    try { Set-RhSemHypervisor } catch {}
    try { Set-RhDefenderJogos } catch {}
    try { $null = Clear-RhFsoOptOut } catch {}
    try { $null = Remove-RhKiller } catch {}
    if ($Completo) {
        try { Set-RhArmazenamentoReservado } catch {}
        try { Remove-RhRecall } catch {}
        try { Disable-RhBitLockerSistema } catch {}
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
