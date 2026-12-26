# =====================================================================
# RhWinOS - roda durante a instalacao do Windows (passo "specialize",
# como SYSTEM) e de novo no 1o login com -Garantir (so confere tarefas).
# =====================================================================
param([switch]$Garantir)
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
Set-RhLog 'Instalar.log'
Write-RhLog ("Instalar.ps1 início (Garantir={0}, usuário={1})" -f $Garantir.IsPresent, [Security.Principal.WindowsIdentity]::GetCurrent().Name)

$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'

function New-RhTarefaXml {
    param([string]$Descricao, [string]$Gatilhos, [string]$Principal, [string]$Script, [string]$Limite,
          [string]$Janela = 'Normal', [string]$Parametros = '', [switch]$SoNaTomada, [int]$OciosoMin = 0)
    $arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle $Janela -File &quot;$RhRaiz\$Script&quot;"
    if ($Parametros) { $arg += " $Parametros" }
    $cmd = $ps
    if ($Janela -eq 'Hidden' -and $Principal -notmatch 'S-1-5-18') {
        # na sessao do usuario o Terminal ignora -WindowStyle Hidden: o conhost --headless nao abre janela
        $cmd = Join-Path $env:SystemRoot 'System32\conhost.exe'
        $arg = "--headless &quot;$ps&quot; $arg"
    }
    $bat = if ($SoNaTomada) { 'true' } else { 'false' }
    $ocioso = if ($OciosoMin -gt 0) { 'true' } else { 'false' }
    $dur = if ($OciosoMin -gt 0) { "PT$($OciosoMin)M" } else { 'PT10M' }
    return @"
<?xml version="1.0" encoding="UTF-16"?>
<Task version="1.2" xmlns="http://schemas.microsoft.com/windows/2004/02/mit/task">
  <RegistrationInfo>
    <Author>RhWinOS</Author>
    <Description>$Descricao</Description>
  </RegistrationInfo>
  <Triggers>
$Gatilhos
  </Triggers>
  <Principals>
    <Principal id="Author">
$Principal
      <RunLevel>HighestAvailable</RunLevel>
    </Principal>
  </Principals>
  <Settings>
    <MultipleInstancesPolicy>IgnoreNew</MultipleInstancesPolicy>
    <DisallowStartIfOnBatteries>$bat</DisallowStartIfOnBatteries>
    <StopIfGoingOnBatteries>$bat</StopIfGoingOnBatteries>
    <AllowHardTerminate>true</AllowHardTerminate>
    <StartWhenAvailable>true</StartWhenAvailable>
    <RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable>
    <IdleSettings>
      <Duration>$dur</Duration>
      <WaitTimeout>PT23H</WaitTimeout>
      <StopOnIdleEnd>false</StopOnIdleEnd>
      <RestartOnIdle>false</RestartOnIdle>
    </IdleSettings>
    <AllowStartOnDemand>true</AllowStartOnDemand>
    <Enabled>true</Enabled>
    <Hidden>false</Hidden>
    <RunOnlyIfIdle>$ocioso</RunOnlyIfIdle>
    <WakeToRun>false</WakeToRun>
    <ExecutionTimeLimit>$Limite</ExecutionTimeLimit>
    <Priority>$(if ($Janela -eq 'Hidden') { 7 } else { 4 })</Priority>
  </Settings>
  <Actions Context="Author">
    <Exec>
      <Command>$cmd</Command>
      <Arguments>$arg</Arguments>
    </Exec>
  </Actions>
</Task>
"@
}

function New-RhGatilhoSemanal([string]$Dia, [string]$Hora) {
    # primeira data no passado, no dia certo (2025-01-05 foi domingo)
    $base = @{ Sunday = '2025-01-05'; Monday = '2025-01-06'; Tuesday = '2025-01-07'; Wednesday = '2025-01-08'; Thursday = '2025-01-09'; Friday = '2025-01-10'; Saturday = '2025-01-11' }[$Dia]
    return "    <CalendarTrigger>`r`n      <StartBoundary>$($base)T$($Hora):00</StartBoundary>`r`n      <Enabled>true</Enabled>`r`n      <ScheduleByWeek>`r`n        <DaysOfWeek>`r`n          <$Dia />`r`n        </DaysOfWeek>`r`n        <WeeksInterval>1</WeeksInterval>`r`n      </ScheduleByWeek>`r`n    </CalendarTrigger>"
}

function Register-RhTarefa([string]$Nome, [string]$Xml) {
    $arq = Join-Path $RhCache "$Nome.xml"
    [IO.File]::WriteAllText($arq, $Xml, [Text.Encoding]::Unicode)
    $saida = & schtasks.exe /Create /TN "\RhWinOS\$Nome" /XML $arq /F 2>&1
    $ok = ($LASTEXITCODE -eq 0)
    if ($ok) { Write-RhLog "Tarefa registrada: \RhWinOS\$Nome" } else { Write-RhLog "Falha ao registrar $Nome : $saida" 'Red' }
    Remove-Item $arq -Force -ErrorAction SilentlyContinue
    return $ok
}

function Test-RhTarefa([string]$Nome) {
    $null = & schtasks.exe /Query /TN "\RhWinOS\$Nome" 2>&1
    return ($LASTEXITCODE -eq 0)
}

# ---- configuracao do sistema (so na instalacao) ----
if (-not $Garantir) {
    try { Set-RhRegistro -Raiz 'HKLM' } catch { Write-RhLog "Registro: $($_.Exception.Message)" 'Red' }
    try { Set-RhServicos } catch { Write-RhLog "Serviços: $($_.Exception.Message)" 'Red' }
    try { Set-RhEnergia } catch { Write-RhLog "Energia: $($_.Exception.Message)" 'Red' }
    Set-RhEstado 'InstaladoEm' (Get-Date -Format 's')
}

# ---- backup MinhasConfiguracoes do pendrive (copia agora: o pendrive ainda esta no PC) ----
try {
    . (Join-Path $RhRaiz 'Importar.ps1')
    Copy-RhMinhasConfiguracoesLocal
} catch { Write-RhLog "MinhasConfiguracoes: $($_.Exception.Message)" 'Yellow' }

# ---- tarefas agendadas ----
$usuarios = '      <GroupId>S-1-5-32-545</GroupId>'
$sistema  = '      <UserId>S-1-5-18</UserId>'
$login = { param($atraso) "    <LogonTrigger>`r`n      <Enabled>true</Enabled>`r`n      <Delay>$atraso</Delay>`r`n    </LogonTrigger>" }

$tarefas = [ordered]@{
    'PrimeiroBoot' = New-RhTarefaXml -Descricao 'RhWinOS: driver da placa de vídeo, componentes dos jogos, Xbox e apps (repete a cada login até concluir).' `
        -Gatilhos (& $login 'PT15S') -Principal $usuarios -Script 'PrimeiroBoot.ps1' -Limite 'PT6H' -Janela 'Normal'
    'Manter' = New-RhTarefaXml -Descricao 'RhWinOS: mantém serviços, energia (90%), otimizações e remove ASUS/Acer/Killer a cada inicialização; reaplica tudo depois de atualização grande do Windows.' `
        -Gatilhos ("    <BootTrigger>`r`n      <Enabled>true</Enabled>`r`n      <Delay>PT1M</Delay>`r`n    </BootTrigger>`r`n" + (& $login 'PT30S')) `
        -Principal $sistema -Script 'Manter.ps1' -Limite 'PT2H' -Janela 'Hidden'
    'Sessao' = New-RhTarefaXml -Descricao 'RhWinOS: a cada login (2 min depois) - tela na taxa máxima, jogos na placa dedicada, tela cheia sem bordas, Steam na bandeja, Lossless.' `
        -Gatilhos (& $login 'PT2M') -Principal $usuarios -Script 'Sessao.ps1' -Limite 'PT30M' -Janela 'Hidden'
    'PontoRestauracaoSemanal' = New-RhTarefaXml -Descricao 'RhWinOS: ponto de restauração semanal (domingo, na tomada, PC parado 10 min, até 10 GB).' `
        -Gatilhos (New-RhGatilhoSemanal 'Sunday' '12:00') -Principal $sistema -Script 'Restauracao.ps1' -Parametros '-Semanal' -Limite 'PT1H' -Janela 'Hidden' -SoNaTomada -OciosoMin 10
    'AtualizarApps' = New-RhTarefaXml -Descricao 'RhWinOS: atualiza os apps e componentes dos jogos (quarta 03:30 ou assim que der; na tomada, PC parado, sem jogo aberto; nunca drivers).' `
        -Gatilhos (New-RhGatilhoSemanal 'Wednesday' '03:30') -Principal $usuarios -Script 'AtualizarApps.ps1' -Limite 'PT2H' -Janela 'Hidden' -SoNaTomada -OciosoMin 10
    'LimpezaSemanal' = New-RhTarefaXml -Descricao 'RhWinOS: limpeza semanal do SSD (temporários com mais de 7 dias, TRIM). Nunca mexe em Downloads, jogos ou saves.' `
        -Gatilhos (New-RhGatilhoSemanal 'Saturday' '04:00') -Principal $sistema -Script 'Limpeza.ps1' -Limite 'PT1H' -Janela 'Hidden' -SoNaTomada -OciosoMin 10
}

foreach ($nome in $tarefas.Keys) {
    if ($Garantir) {
        if ($nome -eq 'PrimeiroBoot' -and (Get-RhEstado 'Concluido') -eq 1) { continue }
        if (Test-RhTarefa $nome) { continue }
    }
    $null = Register-RhTarefa $nome $tarefas[$nome]
}

# ---- Verificar.ps1 e atalho na area de trabalho publica ----
try {
    $desk = [Environment]::GetFolderPath('CommonDesktopDirectory')
    if (-not $desk) { $desk = Join-Path $env:PUBLIC 'Desktop' }
    if (-not (Test-Path $desk)) { New-Item -ItemType Directory -Path $desk -Force | Out-Null }
    $ver = Join-Path $desk 'Verificar.ps1'
    if (-not (Test-Path $ver)) { Copy-Item (Join-Path $RhRaiz 'Verificar.ps1') $ver -Force }
    $lnk = Join-Path $desk 'Verificar RhWinOS.lnk'
    if (-not (Test-Path $lnk)) {
        $sh = New-Object -ComObject WScript.Shell
        $a = $sh.CreateShortcut($lnk)
        $a.TargetPath = $ps
        $a.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$ver`""
        $a.WorkingDirectory = $desk
        $a.IconLocation = "$env:SystemRoot\System32\shell32.dll,23"
        $a.Description = 'Confere cada item do RhWinOS (✅/❌)'
        $a.Save()
        Write-RhLog 'Atalho "Verificar RhWinOS" criado.'
    }
} catch { Write-RhLog "Atalho: $($_.Exception.Message)" 'Yellow' }

# ---- pasta "RhWinOS - Ajustes" e "Reaplicar otimizações" na area de trabalho publica ----
try {
    $desk = [Environment]::GetFolderPath('CommonDesktopDirectory')
    if (-not $desk) { $desk = Join-Path $env:PUBLIC 'Desktop' }
    $pasta = Join-Path $desk 'RhWinOS - Ajustes'
    New-Item -ItemType Directory -Path $pasta -Force | Out-Null
    $i = "$env:SystemRoot\System32\shell32.dll"
    $atalhos = @(
        @{ N = 'Verificar RhWinOS (diagnóstico)';                S = 'Verificar.ps1';      P = '';        I = "$i,23";  D = 'Confere cada item do RhWinOS (✅/❌)' }
        @{ N = 'Tela - usar a maior taxa de atualização';         S = 'Tela.ps1';           P = '';        I = "$i,34";  D = 'Põe a tela na maior taxa (Hz) que ela aceita' }
        @{ N = 'Modo Xbox - ajustar';                             S = 'ModoXbox.ps1';       P = '';        I = "$i,137"; D = 'App Xbox como inicial do Modo Xbox, sem entrar sozinho no boot' }
        @{ N = 'Ponto de restauração - criar agora';              S = 'Restauracao.ps1';    P = '-Agora';  I = "$i,238"; D = 'Cria um ponto de restauração agora' }
        @{ N = 'Atualizar apps agora';                            S = 'AtualizarApps.ps1';  P = '-Agora';  I = "$i,46";  D = 'Atualiza apps e componentes dos jogos (nunca drivers)' }
        @{ N = 'Instalar o que faltou (apps e bibliotecas)';      S = 'Componentes.ps1';    P = '-Tudo';   I = "$i,162"; D = 'Tenta de novo o que o 1º boot não conseguiu instalar' }
        @{ N = 'Exportar minhas configurações';                  S = 'Exportar.ps1';       P = '';        I = "$i,258"; D = 'Backup: Wi-Fi, Lossless, apps, placa por jogo, tema' }
        @{ N = 'Importar minhas configurações';                  S = 'Importar.ps1';       P = '';        I = "$i,45";  D = 'Restaura o backup (.zip)' }
        @{ N = 'Descoberta 1 - ANTES';                            S = 'Descoberta.ps1';     P = '-Antes';  I = "$i,22";  D = 'Foto das configurações antes de ajustar na mão' }
        @{ N = 'Descoberta 2 - DEPOIS';                           S = 'Descoberta.ps1';     P = '-Depois'; I = "$i,22";  D = 'Relatório do que mudou desde o ANTES' }
    )
    foreach ($a in $atalhos) {
        $null = New-RhAtalhoScript -Arquivo (Join-Path $pasta "$($a.N).lnk") -Script $a.S -Parametros $a.P -Icone $a.I -Descricao $a.D
    }
    $null = New-RhAtalho -Arquivo (Join-Path $pasta 'Ponto de restauração - voltar.lnk') -Alvo "$env:SystemRoot\System32\rstrui.exe" -Icone "$env:SystemRoot\System32\rstrui.exe,0" -Descricao 'Volta o PC para um ponto de restauração'
    $null = New-RhAtalho -Arquivo (Join-Path $pasta 'Não perturbe em jogos.lnk') -Alvo "$env:SystemRoot\explorer.exe" -Argumentos 'ms-settings:notifications' -Icone "$i,277" -Descricao 'Configurações > Notificações > Ativar o Não perturbe automaticamente > Ao jogar um jogo'
    Copy-Item (Join-Path $RhRaiz 'RhWinOS.winhance') (Join-Path $pasta 'RhWinOS.winhance') -Force -ErrorAction SilentlyContinue
    Set-Content -Path (Join-Path $pasta 'Winhance - como usar o RhWinOS.winhance.txt') -Encoding UTF8 -Value @(
        'O Winhance já vem instalado pelo RhWinOS (1º boot).'
        ''
        'O RhWinOS já aplica sozinho os ajustes importantes. Se quiser também os ajustes'
        'extras de privacidade, Explorer, menu Iniciar e barra de tarefas do kit:'
        '  1. Abra o Winhance'
        '  2. Importar configuração > escolha o RhWinOS.winhance desta pasta'
        '  3. Aplicar'
        ''
        'O RhWinOS.winhance foi revisado: não religa o SysMain, não mexe em energia,'
        'não remove Xbox/Store/Edge e não liga o Modo Xbox no boot.'
    )
    $null = New-RhAtalhoScript -Arquivo (Join-Path $desk 'RhWinOS - Reaplicar otimizações.lnk') -Script 'Reaplicar.ps1' -Icone "$i,238" -Descricao 'Reaplica todas as otimizações do RhWinOS (resolve quase todo ❌ do Verificar)'
    Write-RhLog 'Pasta "RhWinOS - Ajustes" pronta.'
} catch { Write-RhLog "Pasta de ajustes: $($_.Exception.Message)" 'Yellow' }

Write-RhLog 'Instalar.ps1 fim.'
exit 0
