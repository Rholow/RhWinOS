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
    param([string]$Descricao, [string]$Gatilhos, [string]$Principal, [string]$Script, [string]$Limite, [string]$Janela = 'Normal')
    $arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle $Janela -File &quot;$RhRaiz\$Script&quot;"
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
    <DisallowStartIfOnBatteries>false</DisallowStartIfOnBatteries>
    <StopIfGoingOnBatteries>false</StopIfGoingOnBatteries>
    <AllowHardTerminate>true</AllowHardTerminate>
    <StartWhenAvailable>true</StartWhenAvailable>
    <RunOnlyIfNetworkAvailable>false</RunOnlyIfNetworkAvailable>
    <IdleSettings>
      <StopOnIdleEnd>false</StopOnIdleEnd>
      <RestartOnIdle>false</RestartOnIdle>
    </IdleSettings>
    <AllowStartOnDemand>true</AllowStartOnDemand>
    <Enabled>true</Enabled>
    <Hidden>false</Hidden>
    <RunOnlyIfIdle>false</RunOnlyIfIdle>
    <WakeToRun>false</WakeToRun>
    <ExecutionTimeLimit>$Limite</ExecutionTimeLimit>
    <Priority>4</Priority>
  </Settings>
  <Actions Context="Author">
    <Exec>
      <Command>$ps</Command>
      <Arguments>$arg</Arguments>
    </Exec>
  </Actions>
</Task>
"@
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

# ---- tarefas agendadas ----
$xmlPrimeiro = New-RhTarefaXml -Descricao 'RhWinOS: driver da placa de vídeo, app Xbox e Gaming Services (repete a cada login até concluir).' `
    -Gatilhos "    <LogonTrigger>`r`n      <Enabled>true</Enabled>`r`n      <Delay>PT15S</Delay>`r`n    </LogonTrigger>" `
    -Principal '      <GroupId>S-1-5-32-545</GroupId>' `
    -Script 'PrimeiroBoot.ps1' -Limite 'PT4H' -Janela 'Normal'

$xmlManter = New-RhTarefaXml -Descricao 'RhWinOS: mantém serviços, energia (90%) e remove ASUS/Acer a cada inicialização.' `
    -Gatilhos "    <BootTrigger>`r`n      <Enabled>true</Enabled>`r`n      <Delay>PT1M</Delay>`r`n    </BootTrigger>`r`n    <LogonTrigger>`r`n      <Enabled>true</Enabled>`r`n      <Delay>PT30S</Delay>`r`n    </LogonTrigger>" `
    -Principal '      <UserId>S-1-5-18</UserId>' `
    -Script 'Manter.ps1' -Limite 'PT1H' -Janela 'Hidden'

if ($Garantir) {
    if ((Get-RhEstado 'Concluido') -ne 1 -and -not (Test-RhTarefa 'PrimeiroBoot')) { $null = Register-RhTarefa 'PrimeiroBoot' $xmlPrimeiro }
    if (-not (Test-RhTarefa 'Manter')) { $null = Register-RhTarefa 'Manter' $xmlManter }
} else {
    $null = Register-RhTarefa 'PrimeiroBoot' $xmlPrimeiro
    $null = Register-RhTarefa 'Manter' $xmlManter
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

Write-RhLog 'Instalar.ps1 fim.'
exit 0
