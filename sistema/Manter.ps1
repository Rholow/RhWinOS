# =====================================================================
# RhWinOS - manutencao (tarefa SYSTEM a cada inicializacao)
# Mantem os itens 3, 5, 6 e 7 mesmo depois de atualizacoes do Windows
# ou de instaladores de driver: servicos, energia e nada de ASUS/Acer.
# =====================================================================
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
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
Write-RhLog '--- fim ---'
exit 0
