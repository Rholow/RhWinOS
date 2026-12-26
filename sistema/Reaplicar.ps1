# =====================================================================
# RhWinOS - Reaplicar otimizacoes (atalho "RhWinOS - Reaplicar otimizações")
# Resolve quase todo ❌ do Verificar. Depois, reinicie.
# =====================================================================
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
Assert-RhElevado $PSCommandPath
. (Join-Path $RhRaiz 'Ajustes.ps1')
. (Join-Path $RhRaiz 'Sessao.ps1')
Set-RhLog 'Reaplicar.log'
try { $Host.UI.RawUI.WindowTitle = 'RhWinOS - reaplicando otimizações' } catch {}
Write-RhLog '--- reaplicar otimizações ---' 'Cyan'
try { Set-RhRegistro -Raiz 'HKLM' } catch {}
try { Set-RhServicos } catch {}
try { Set-RhEnergia } catch {}
try { $null = Remove-RhAsusAcer } catch {}
try { Invoke-RhAjustes -Completo } catch {}
try { $null = Invoke-RhSessao } catch {}
Write-RhLog '--- fim ---' 'Green'
$r = Show-RhAviso "Otimizações reaplicadas.`n`nReiniciar agora para valer tudo?" 'RhWinOS' (4 + 64)
if ($r -eq 6) { Restart-Computer -Force }
exit 0
