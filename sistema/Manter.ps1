# =====================================================================
# RhWinOS - manutencao (tarefa SYSTEM a cada inicializacao)
# Mantem os itens 3, 5, 6 e 7 mesmo depois de atualizacoes do Windows
# ou de instaladores de driver: servicos, energia e nada de ASUS/Acer/Killer.
# Tambem mantem os ajustes do kit AllyOS (tarefas, TRIM, Defender nos jogos) e,
# depois de uma atualizacao grande do Windows, reaplica TODAS as otimizacoes.
# =====================================================================
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
. (Join-Path $RhRaiz 'Ajustes.ps1')
Set-RhLog 'Manter.log'

# log curto: guarda so as ultimas ~2000 linhas
try {
    if ((Test-Path $script:RhArquivoLog) -and (Get-Item $script:RhArquivoLog).Length -gt 1MB) {
        $ult = Get-Content $script:RhArquivoLog -Tail 2000
        Set-Content -Path $script:RhArquivoLog -Value $ult -Encoding UTF8
    }
} catch {}

Write-RhLog '--- manutenção ---'
try { Set-RhRegistro -Raiz 'HKLM' } catch {}
try { Set-RhServicos } catch {}
try { Set-RhEnergia } catch {}
try { $null = Remove-RhAsusAcer } catch {}
try { Set-RhContaAdmin } catch {}
if (Test-RhAtualizacaoGrande) {
    Write-RhLog ("Windows mudou de versão ({0} -> {1}): reaplicando todas as otimizações." -f (Get-RhEstado 'AjustesCompletosBuild'), (Get-RhBuildWindows)) 'Cyan'
    try { Invoke-RhAjustes -Completo } catch {}
} else {
    try { Invoke-RhAjustes } catch {}
}
Write-RhLog '--- fim ---'
exit 0
