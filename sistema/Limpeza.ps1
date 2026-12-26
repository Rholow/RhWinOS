# =====================================================================
# RhWinOS - limpeza semanal do SSD (tarefa SYSTEM, so na tomada)
#   - temporarios do Windows e dos usuarios com mais de 7 dias
#   - lixeira com mais de 30 dias e temporarios: Sensor de Armazenamento (politica)
#   - cache de entrega de atualizacoes, relatorios de erro antigos
#   - TRIM do SSD
# NUNCA toca na pasta Downloads, em jogos, saves ou no cache de shaders.
# =====================================================================
$ErrorActionPreference = 'Continue'
. (Join-Path $env:SystemDrive 'RhWinOS\Comum.ps1')
Set-RhLog 'Limpeza.log'
if (-not (Test-RhNaTomada)) { Write-RhLog 'Fora da tomada: fica para a próxima.'; exit 0 }
if (Test-RhJogoAberto) { Write-RhLog 'Jogo aberto: fica para a próxima.'; exit 0 }

function Remove-RhAntigos([string]$Pasta, [int]$Dias) {
    if (-not (Test-Path -LiteralPath $Pasta)) { return 0 }
    $limite = (Get-Date).AddDays(-$Dias)
    $n = 0
    Get-ChildItem -LiteralPath $Pasta -Recurse -Force -File -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -lt $limite -and $_.FullName -notmatch '(?i)\\(D3DSCache|DXCache|GLCache|NV_Cache|DxCache|VkCache|ShaderCache)\\' } |
        ForEach-Object { try { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction Stop; $n++ } catch {} }
    # pastas vazias que sobraram
    Get-ChildItem -LiteralPath $Pasta -Recurse -Force -Directory -ErrorAction SilentlyContinue |
        Sort-Object { $_.FullName.Length } -Descending |
        Where-Object { $_.LastWriteTime -lt $limite -and @(Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue).Count -eq 0 } |
        ForEach-Object { try { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction Stop } catch {} }
    return $n
}

Write-RhLog '--- limpeza semanal ---'
$total = 0
$total += Remove-RhAntigos (Join-Path $env:SystemRoot 'Temp') 7
foreach ($u in @(Get-ChildItem (Join-Path $env:SystemDrive 'Users') -Directory -Force -ErrorAction SilentlyContinue)) {
    if ($u.Name -in @('Public', 'Default', 'Default User', 'All Users')) { continue }
    $total += Remove-RhAntigos (Join-Path $u.FullName 'AppData\Local\Temp') 7
}
$total += Remove-RhAntigos (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportArchive') 30
$total += Remove-RhAntigos (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportQueue') 30
$total += Remove-RhAntigos (Join-Path $RhRaiz 'cache\apps') 7
try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop } catch {}
Write-RhLog "Arquivos antigos apagados: $total"

foreach ($v in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' -and $_.FileSystem -match 'NTFS|ReFS' })) {
    try { Optimize-Volume -DriveLetter $v.DriveLetter -ReTrim -ErrorAction Stop; Write-RhLog "TRIM: $($v.DriveLetter):" } catch {}
}
Write-RhLog '--- fim ---'
exit 0
