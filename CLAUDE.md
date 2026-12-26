# RhWinOS — instruções para o Claude

**Leia este arquivo e o `docs/PLANO.md` inteiros antes de qualquer mudança.**
Ao terminar um prompt, atualize `docs/PLANO.md` (onde parou, próximo passo) e dê push.

## O que é
AllyOS para PC genérico: Windows 11 pt-BR x64 para qualquer notebook/desktop com
Intel HD/Iris/Arc, AMD Radeon ou NVIDIA. Foco 100% em jogos (nada de escritório/empresa).
Dono: Rholow. Repositório `Rholow/RhWinOS`, ramo `main`.

## Regras fixas (do Rholow)
- Não pedir permissão/confirmação: commit e push direto no `main`.
- **Nada roda no PC do Rholow.** Baixar, montar, compilar, gerar ISO e publicar: tudo no
  GitHub Actions (runner `windows-latest`).
- Não parar para teste entre etapas. O único teste é o do sistema completo, no fim, feito por ele
  (`docs/TESTE_FINAL.md`).
- Nada de instalação manual: tudo vem na ISO ou é baixado sozinho no 1º boot.
- **SEM Winhanced** (não instalar, não baixar, não citar no 1º boot nem em atualização).
  Atenção: **Winhance** (memstechtips, sem "d") é OUTRO programa e é desejado (Prompt 2).
- Sem drivers/software do Nitro, Acer/NitroSense, ASUS ou **Killer** (o driver de rede do Wi-Fi/cabo fica).
- SysMain desativado; CPU máx. 90% AC/DC; boot sempre na área de trabalho (Modo Xbox nunca é o principal).
- **Sem nada da Acer ou da ASUS** (Armoury Crate, ASUS System Analysis/Diagnosis, MyASUS, Acer...).
- Não mexer em: Xbox Live/Gaming Services, áudio, rede/Wi-Fi, Bluetooth, Windows Update,
  Windows Defender, Plug and Play, Agendador de Tarefas, Biometria, Servidor, Estação de trabalho.
- Edge Update fica em **Manual** (não Desativado).
- Verificar.ps1: Defender tem que aparecer ✅ quando estiver ligado (o erro antigo do Ally mostrava
  sempre ❌).

## ISO base
- Google Drive do Rholow, ID `1rbB0CTn8sGgG9jLhcLhYypMCNfUiJRqQ` (`Win11_pt-BR_x64.iso`,
  8.731.574.272 bytes). Baixada com `gdown` no runner; tamanho conferido.
- O arquivo tem que estar como **"Qualquer pessoa com o link"**. Se não estiver, o workflow para
  com erro claro dizendo isso.

## Estrutura
| Caminho | Para quê |
|---|---|
| `.github/workflows/build-iso.yml` | Workflow (push no main + manual). Entrada `fonte`: `drive` (padrão) ou `avaliacao` (valida o processo com a ISO de avaliação da Microsoft e gera Release **rascunho**). |
| `build/Build-ISO.ps1` | Monta a ISO no runner (download, edições, imagem, boot.wim, oscdimg, partes, JUNTAR.bat, LEIA-ME). |
| `build/Resolver-Drivers.ps1` | Guarda na ISO uma cópia de reserva dos links oficiais de driver. |
| `build/LEIA-ME.modelo.txt` | Modelo do LEIA-ME.txt do Release. |
| `iso/autounattend.xml` | Instalação automática. |
| `sistema/` | Vai para `C:\RhWinOS` dentro da imagem. |
| `sistema/Config.psd1` | **Lista única** de serviços, registro, apps removidos (usada no build E no PC). |
| `sistema/Comum.ps1` | Funções: log, registro, serviços, energia, limpeza ASUS/Acer/Killer, placas, tela (Hz), pastas de jogos, placa dedicada, Defender, winget, GitHub, instalador silencioso, atalhos, ponto de restauração. |
| `sistema/Instalar.ps1` | Roda no passo specialize (SYSTEM) e no 1º login (`-Garantir`). Registra as tarefas e cria a pasta "RhWinOS - Ajustes". |
| `sistema/PrimeiroBoot.ps1` | Tarefa a cada login até concluir: driver de vídeo, componentes, Store, apps do kit, otimizações completas, MinhasConfiguracoes, ponto de restauração. |
| `sistema/Drivers-GPU.ps1` | Driver oficial Intel/AMD/NVIDIA pelo ID da placa. |
| `sistema/Componentes.ps1` | VC++/DirectX/.NET/XNA/OpenAL/Steam/7-Zip (winget), Xbox/Gaming Services/Identity/Game Bar (Store), Winhance, HelixSR, SCSKiller, NVIDIA App. `-Tudo` = atalho "Instalar o que faltou". |
| `sistema/Ajustes.ps1` | Tarefas de fundo, TRIM, fsutil (último acesso/8.3), svchost pela RAM, hypervisor off (se nada usa), Defender nos jogos, FSO, Killer; `-Completo`: armazenamento reservado, Recall, BitLocker (1 vez), WinSxS. |
| `sistema/Sessao.ps1` | Tarefa a cada login (2 min, sem janela): HKCU, Hz máximo, placa dedicada, Steam na bandeja, OneDrive fora, Lossless. |
| `sistema/Manter.ps1` | Tarefa SYSTEM a cada boot: serviços, energia 90%, ajustes, remove ASUS/Acer/Killer; tudo de novo após atualização grande. |
| `sistema/Restauracao.ps1`, `AtualizarApps.ps1`, `Limpeza.ps1` | Tarefas semanais (domingo / quarta 03:30 / sábado), só na tomada. |
| `sistema/Exportar.ps1`, `Importar.ps1` | Backup "MinhasConfiguracoes" (.zip em Documentos\RhWinOS-Backup; restaurado do pendrive no 1º boot). |
| `sistema/Descoberta.ps1`, `Reaplicar.ps1`, `Tela.ps1`, `ModoXbox.ps1` | Atalhos da pasta "RhWinOS - Ajustes". |
| `sistema/RhWinOS.winhance` | Configuração do Winhance revisada (sem SysMain, energia, remoção de Xbox/Store/Edge, Modo Xbox no boot). |
| `sistema/LosslessScaling-Settings.xml` | Modelo do Lossless (`{HZ}` = Hz da tela). |
| `sistema/Verificar.ps1` | ✅/❌ de cada item (vai também para a área de trabalho pública). Seção 18 confere todo o `Registro` do `Config.psd1` (menos os `Opcional`). |
| `docs/PLANO.md` | Plano / onde parou / próximo passo. |
| `docs/TESTE_FINAL.md` | Lista do teste final no notebook. |

## Convenções
- Scripts `.ps1`/`.psd1` em **UTF-8 com BOM** (o PowerShell 5.1 do Windows precisa disso para acentos).
- Scripts do sistema rodam no **Windows PowerShell 5.1**; o build roda no **pwsh 7** do runner.
- Antes de push, checar sintaxe com o parser do PowerShell (`[Parser]::ParseFile`).
- Serviço/registro novo: adicionar só no `Config.psd1` (build, Instalar, Manter, Sessao e Verificar leem dele).
  Chave que o Windows pode proteger: `Opcional = $true` (o Verificar não conta como erro).
- Prompt 3 (kit Optimize/Tweaks): **não** trazer `DeviceForm`, SysMain/MemoryCompression, exclusão de drivers do
  Windows Update, Killer/NitroSense, "RTX 3050" fixo, nem `SecureBiometrics` (regra da Biometria).
- Mensagens para o usuário em português do Brasil.
- Funções que devolvem lista: não usar `return ,$lista` quando o chamador usa pipeline (`@(f | ...)`);
  atribua primeiro (`$x = f`) ou devolva sem a vírgula.
- O repositório e os Releases são **públicos**: nunca pôr backup do usuário (.zip com senhas do Wi-Fi) no repo ou na ISO.
