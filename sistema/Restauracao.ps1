# =====================================================================
# RhWinOS - pontos de restauracao
#   -Semanal : tarefa de domingo (so na tomada, PC parado, sem jogo aberto)
#   -Agora   : atalho "Ponto de restauracao - criar agora"
# O Windows guarda ate 10 GB e apaga os mais velhos. Nao mexe em jogos, saves ou arquivos.
# =====================================================================
param([switch]$Semanal, [switch]$Agora, [string]$Descricao = '')
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
if ($Agora) { Assert-RhElevado $PSCommandPath '-Agora' }
Set-RhLog 'Restauracao.log'

if ($Semanal) {
    if (-not (Test-RhNaTomada)) { Write-RhLog 'Semanal: fora da tomada, fica para depois.'; exit 0 }
    if (Test-RhJogoAberto) { Write-RhLog 'Semanal: jogo aberto, fica para depois.'; exit 0 }
    if (-not $Descricao) { $Descricao = 'RhWinOS - semanal ' + (Get-Date -Format 'dd/MM/yyyy') }
} elseif (-not $Descricao) {
    $Descricao = 'RhWinOS - manual ' + (Get-Date -Format 'dd/MM/yyyy HH:mm')
}

$ok = New-RhPontoRestauracao $Descricao
if ($Agora) {
    if ($ok) { $null = Show-RhAviso "Ponto de restauração criado:`n$Descricao" 'RhWinOS' 64 }
    else { $null = Show-RhAviso "Não consegui criar o ponto de restauração.`nVeja C:\RhWinOS\logs\Restauracao.log" 'RhWinOS' 48 }
}
exit 0
