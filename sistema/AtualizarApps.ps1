# =====================================================================
# RhWinOS - atualizacao semanal dos apps (quarta 03:30 ou na proxima vez que der)
# So na tomada, com o PC parado e sem jogo aberto. NUNCA mexe em drivers.
#   componentes dos jogos (winget), apps Xbox da Store, Winhance, HelixSR, SCSKiller
#   (Steam, Lossless, NVIDIA App e SCSKiller tambem se atualizam sozinhos)
#   -Agora : atalho "Atualizar apps agora" (ignora tomada/horario)
# =====================================================================
param([switch]$Agora)
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
. (Join-Path $RhRaiz 'Componentes.ps1')
if ($Agora) { Assert-RhElevado $PSCommandPath '-Agora' }
Set-RhLog 'AtualizarApps.log'

if (-not $Agora) {
    if (-not (Test-RhNaTomada)) { Write-RhLog 'Fora da tomada: fica para a próxima.'; exit 0 }
    if (Test-RhJogoAberto) { Write-RhLog 'Jogo aberto: fica para a próxima.'; exit 0 }
}
Write-RhLog '--- atualização dos apps ---'
$wg = Get-RhWinget -Tentativas 8
if ($wg) {
    $null = & $wg source update --disable-interactivity 2>&1
    foreach ($c in $RhCfg.Componentes) {
        if ((Get-RhEstado "Comp_$($c.Id)") -ne 'ok') { continue }
        & $wg upgrade --id $c.Id --exact --source winget --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
        $cod = $LASTEXITCODE
        if ($cod -eq 0) { Write-RhLog "  $($c.Nome): atualizado" 'Green' }
        elseif ($RhWingetOk -notcontains $cod) { Write-RhLog "  $($c.Nome): winget $cod" 'Yellow' }
        if (-not $Agora -and (Test-RhJogoAberto)) { Write-RhLog 'Jogo abriu: paro aqui.'; exit 0 }
    }
    foreach ($a in $RhCfg.Loja) {
        & $wg upgrade --id $a.Id --source msstore --exact --silent --accept-package-agreements --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
        if ($LASTEXITCODE -eq 0) { Write-RhLog "  $($a.Nome): atualizado" 'Green' }
    }
} else { Write-RhLog 'winget não disponível.' 'Yellow' }

foreach ($nome in @('Winhance', 'HelixSR', 'SCSKiller')) {
    if ((Get-RhEstado "Kit_$nome") -ne 'ok') { continue }
    if (-not $Agora -and (Test-RhJogoAberto)) { Write-RhLog 'Jogo abriu: paro aqui.'; exit 0 }
    try {
        $ok = Install-RhApp $nome -Atualizar
        Write-RhLog ("  {0}: {1}" -f $nome, $(if ($ok) { 'em dia' } else { 'não consegui atualizar' }))
    } catch {}
}
Write-RhLog '--- fim ---'
if ($Agora) { $null = Show-RhAviso 'Apps atualizados (veja C:\RhWinOS\logs\AtualizarApps.log).' 'RhWinOS' 64 }
exit 0
