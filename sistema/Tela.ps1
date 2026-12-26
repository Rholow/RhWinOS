# =====================================================================
# RhWinOS - atalho "Tela - usar a maior taxa de atualizacao"
# Poe a tela principal na maior taxa (Hz) que ela aceita na resolucao atual
# e ajusta o alvo do Lossless Scaling para a mesma taxa.
# (Isto ja roda sozinho a cada login; o atalho e para quando trocar de monitor.)
# =====================================================================
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
. (Join-Path $RhRaiz 'Sessao.ps1')
Set-RhLog 'Sessao.log'
$antes = Get-RhTaxaTela
$hz = Set-RhTaxaMaxima
try { Set-RhLossless $hz } catch {}
if ($hz -le 0) { $null = Show-RhAviso 'Não consegui ler a taxa da tela.' 'RhWinOS - Tela' 48; exit 0 }
$msg = if ($hz -gt $antes.Atual) { "Tela: $($antes.Atual) Hz -> $hz Hz (a maior que ela aceita)." } else { "A tela já está na maior taxa: $hz Hz." }
$null = Show-RhAviso ($msg + "`n`nSe o monitor aceita mais e não aparece aqui, instale o driver da placa (o 1º boot faz isso) e use o cabo DisplayPort/HDMI 2.0 ou melhor.") 'RhWinOS - Tela' 64
exit 0
