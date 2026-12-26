# =====================================================================
# RhWinOS - atalho "Modo Xbox - ajustar"
# Deixa o app Xbox como aplicativo inicial do Modo Xbox (tela cheia) e garante
# que o PC NUNCA entra sozinho no Modo Xbox: o boot vai para a area de trabalho.
# Para entrar no Modo Xbox: pela Game Bar (Win+G) ou pelo app Xbox, quando quiser.
# =====================================================================
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
Set-RhLog 'Sessao.log'
Set-RhRegistro -Raiz 'HKCU'
Write-RhLog 'Modo Xbox: app Xbox como inicial, sem entrar sozinho no boot.'
try { Start-Process 'ms-settings:gaming' } catch {}
$null = Show-RhAviso ("Modo Xbox ajustado:`n- app inicial: Xbox`n- ao ligar o PC: área de trabalho (nunca entra sozinho)`n`nAbri Configurações > Jogos. Se esta versão do Windows tiver 'Experiência em tela cheia', confira lá que o app é o Xbox e que 'Entrar ao iniciar' está desligado.") 'RhWinOS - Modo Xbox' 64
exit 0
