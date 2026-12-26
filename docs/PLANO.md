# RhWinOS — Plano e estado

> Ler inteiro antes de qualquer mudança (junto com `CLAUDE.md`). Atualizar ao fim de cada prompt.

## Objetivo
ISO `RhWinOS-Generico_AAAAMMDD.iso` (Windows 11 pt-BR para jogos, PC genérico) gerada 100% no
GitHub Actions e publicada no Release em partes de 1,9 GB + `JUNTAR.bat` + `LEIA-ME.txt` + SHA256.

## Requisitos e onde cada um é feito
| # | Requisito | Onde |
|---|---|---|
| 1 | Instalação automática pt-BR/ABNT2/São Paulo, conta local, sem privacidade, libera PC recusado | `iso/autounattend.xml`, LabConfig no `boot.wim` (build), `Config.psd1` (OOBE/MoSetup) |
| 2 | Sem Winhanced | nada no projeto o baixa; `Verificar` confere |
| 3 | Sem ASUS/Acer | WPBT bloqueado (`Config.psd1`), `Remove-RhAsusAcer` (`Comum.ps1`) no 1º boot e a cada boot (`Manter.ps1`) |
| 4 | Driver de vídeo pelo ID, oficial | `Drivers-GPU.ps1` (Intel: catálogo Intel DSA; NVIDIA: API oficial; AMD: página oficial; reserva: Windows Update), repete a cada login até dar certo |
| 5 | SysMain desativado | `Config.psd1` → offline no build + `Set-RhServicos` |
| 6 | Serviços desativados / Edge Update Manual | `Config.psd1` (`ServicosDesativar`, `ServicosManual`) → offline + specialize + `Manter.ps1` |
| 7 | 90% máx. processador AC/DC em todos os planos, Alto desempenho ativo | `Set-RhEnergia` (specialize, depois do driver no 1º boot e a cada boot) |
| 8 | Modo de Jogo, HAGS, VRR, sem DVR, inicialização limpa, telemetria mínima | `Config.psd1` (offline no perfil padrão + HKCU no 1º boot) |
| 9 | Modo Xbox (app Xbox inicial, sem entrar sozinho) + Xbox/Gaming Services via winget | `GamingHomeApp` no `Config.psd1`; `Install-RhXbox` em `PrimeiroBoot.ps1` |
| 10 | Verificar.ps1 na área de trabalho (Defender ✅ quando ligado) | `sistema/Verificar.ps1` + atalho "Verificar RhWinOS" |

### Prompt 2 — kit AllyOS - PC trazido para o RhWinOS (adaptado a PC genérico)
| # | Requisito | Onde |
|---|---|---|
| P2.1 | VC++ 2005-2022, DirectX legado, .NET 3.5/6/8/9/10, XNA, OpenAL, Steam na bandeja | `Config.psd1` (`Componentes`), `Componentes.ps1` (winget, 3 tentativas), .NET 3.5 offline no build (`sources\sxs`) |
| P2.2 | VBS/HVCI off, Defender sem pastas de jogos e ~20% CPU, SAC off, FTH off, tela cheia sem bordas, VRR, cache de shaders, animações off, 21 tarefas off, TRIM, WinSxS, armazenamento reservado | `Config.psd1` (`Registro`, `TarefasDesligar`) + `Ajustes.ps1` + `Set-RhDefenderJogos`/`Clear-RhFsoOptOut` (`Comum.ps1`) |
| P2.3 | Maior taxa da tela | `Set-RhTaxaMaxima` (EnumDisplaySettings/ChangeDisplaySettingsEx) a cada login (`Sessao.ps1`) + atalho Tela |
| P2.4 | Jogos na placa dedicada (duas placas) | `Set-RhJogosNaDedicada` (UserGpuPreferences `GpuPreference=2;`, Steam/bibliotecas/Epic/GOG/EA/Ubisoft/XboxGames) a cada login |
| P2.5 | Winhance + RhWinOS.winhance, HelixSR, SCSKiller, Lossless (alvo = Hz), NVIDIA App só NVIDIA | `Componentes.ps1` (`Install-RhApps`: GitHub oficial com SHA256 do release, winget de reserva; NVIDIA App pela página oficial + assinatura), `Sessao.ps1` (Lossless) |
| P2.6 | Ponto de restauração no fim e semanal, update semanal na tomada, limpeza semanal, sem reinício 8h-2h, reaplicar após update grande | `Restauracao.ps1`, `AtualizarApps.ps1`, `Limpeza.ps1` (tarefas em `Instalar.ps1`), `Config.psd1` (ActiveHours, StorageSense), `Manter.ps1` (compara `CurrentBuild`) |
| P2.7 | Pasta "RhWinOS - Ajustes" com os atalhos do kit | `Instalar.ps1` (+ `Tela.ps1`, `ModoXbox.ps1`, `Descoberta.ps1`, `Exportar.ps1`, `Importar.ps1`, `Reaplicar.ps1`) |
| P2.8 | Verificar com tudo isso | `Verificar.ps1` seções 11–17 |
| P2.9 | MinhasConfiguracoes restaurada no 1º boot | pasta `MinhasConfiguracoes` na raiz da ISO/pendrive; `Importar.ps1 -PrimeiroBoot` (aceita .zip do AllyOS) |

### Prompt 3 — conferência item por item com o `Optimize-AllyOS.ps1` e o `Tweaks.ps1` do kit antigo
(conteúdo dos dois scripts mandado pela outra sessão, lido do Drive do Rholow)
| # | Item do kit | Onde |
|---|---|---|
| P3.1 | 20 tarefas de fundo (faltavam KernelCeipTask e Device User) | `Config.psd1` `TarefasDesligar` (23: as 20 + FamilySafety ×2 + Sqm-Tasks que já estavam) |
| P3.2 | Serviços extras: dmwappushservice, MapsBroker, RetailDemo, Fax, RemoteRegistry, WMPNetworkSvc (DiagTrack e WerSvc já estavam) | `Config.psd1` `ServicosDesativar` |
| P3.3 | Registro do Tweaks: 163 valores; 162 iguais no `Config.psd1` (97 novos + 3 corrigidos: NetworkThrottlingIndex=10, MenuShowDelay="50", ordem do DirectXUserGlobalSettings) | `Config.psd1` `Registro` (aplicado offline no build, a cada boot em HKLM e a cada login em HKCU) |
| P3.4 | Sensor de Armazenamento sem política (usuário pode mudar), configuração no HKCU `StoragePolicy` | `Config.psd1` (políticas → `Remover`) |
| P3.5 | Recall removido | `Remove-RecallOffline` (Build-ISO) + `Remove-RhRecall` (`Ajustes -Completo`) |
| P3.6 | OneDrive desinstalado | `Remove-RhOneDrive` (`Comum.ps1`) no `Sessao.ps1` (1 vez por usuário e de novo após atualização grande) + política `DisableFileSyncNGSC` |
| P3.7 | fsutil disablelastaccess 1 / 8dot3name 1 / TRIM | `Set-RhSistemaArquivos` + `Set-RhTrim` (`Ajustes.ps1`, a cada boot) |
| P3.8 | Defender: steamapps de cada biblioteca, XboxGames, D3DSCache, NVIDIA DXCache/GLCache (só NVIDIA), AMD DxCache/VkCache (só AMD), SCSKiller; CPU 20% | `Get-RhExclusoesDefender` / `Set-RhDefenderJogos` (`Comum.ps1`) |
| P3.9 | Tira DISABLEDXMAXIMIZEDWINDOWEDMODE de todos os .exe a cada login | `Clear-RhFsoOptOut` (já existia, `Sessao.ps1`) |
| P3.10 | SvcHostSplitThresholdInKB = RAM | `Set-RhSvcHostSplit` (`Ajustes.ps1`, a cada boot) |
| P3.11 | StartComponentCleanup; BitLocker desligado se estiver ligado | `Invoke-RhLimpezaWinSxS` (já existia); `Disable-RhBitLockerSistema` (1º boot, uma vez) |
| P3.12 | hypervisorlaunchtype/vsmlaunchtype off se não tiver VirtualMachinePlatform | `Set-RhSemHypervisor` (também respeita Hyper-V, Plataforma do Hipervisor e Área Restrita) |
| P3.13 | Verificar com tudo isso | `Verificar.ps1` seção 18 (inclui "Registro do kit: X de Y") + 13 e 16 atualizadas |

## Decisões tomadas
- Edições mantidas: **Home, Home Single Language e Pro** (notebook com chave na BIOS escolhe sozinho;
  PC sem chave mostra a escolha de edição). Escolha do **disco** fica manual de propósito (não apagar disco errado).
- Conta local **Jogador**, sem senha, administradora, login automático na 1ª vez.
- Imagem final em `install.esd` (compressão recovery) para baixar menos; se falhar, `install.wim` máx.
  Não divido em `.swm` (não é garantido que o instalador ache sozinho); Rufus cuida do arquivo > 4 GB.
- OneDrive não é instalado (tirado do login do perfil padrão). Apps de escritório/propaganda removidos (`AppsRemover`).
- BitLocker automático desligado (`PreventDeviceEncryption`), widgets desligados.
- Telemetria: política `AllowTelemetry=0` + serviço DiagTrack desativado.
- Modo Xbox: só `GamingHomeApp` = app Xbox. Não marco o PC como portátil (`DeviceForm`), então ele não entra
  sozinho na tela inteira. Não achei documentação da chave "entrar ao ligar"; o padrão em notebook/desktop é desligado.
- Prompt 2: **Winhance ≠ Winhanced**. O Winhance não tem modo de linha de comando para aplicar uma configuração
  (docs v26.12), então o RhWinOS aplica sozinho os ajustes importantes e deixa o `RhWinOS.winhance` pronto para
  importar com 1 clique (pasta "RhWinOS - Ajustes"). Revisado: sem SysMain, sem energia, sem remover
  Xbox/Store/Edge, sem Modo Xbox no boot, sem desligar serviços que a regra manda deixar.
- Prompt 2: Lossless Scaling é pago (Steam, appid 993090): não dá para baixar sem login. O RhWinOS deixa a
  configuração pronta (alvo = Hz da tela) e abre `steam://install/993090` uma vez, depois do login na Steam.
- Prompt 2: o backup MinhasConfiguracoes tem senhas do Wi-Fi em texto puro e o repositório/Releases são públicos:
  **nunca** vai para a ISO. A ISO traz a pasta vazia `MinhasConfiguracoes` (com LEIA-ME); o Rholow copia o .zip
  para lá no pendrive e o 1º boot restaura (Wi-Fi, Lossless, winget import, placa por jogo, tema, papel de parede).
- Prompt 2: Killer: só software (serviços, app Control Center, pacotes SoftwareComponent/Extension). O driver de
  rede (classe Net) fica. Não desinstalo programas pelo nome (jogos com "Killer" no nome).
- Prompt 2: os scripts do kit antigo (FirstLogon, Optimize, Tweaks, ...) não foram lidos (o modo automático da sessão
  bloqueou ler/copiar esses arquivos baixados). Tudo foi refeito a partir do README, config.psd1, Build, Common,
  LosslessScaling-Settings.xml e AllyOS.winhance do kit.
- Prompt 3: **ficaram de fora de propósito** (pedido do Rholow ou regra fixa): `DeviceForm=0x2E` (faria o PC
  entrar no Modo Xbox), religar SysMain / `Enable-MMAgent -MemoryCompression`, `ExcludeWUDriversInQualityUpdate` e
  `SearchOrderConfig=0` (Windows Update continua trazendo drivers), tudo do Killer/NitroSense e "RTX 3050" fixo
  (placa dedicada vale para qualquer NVIDIA/AMD). `Scenarios\SecureBiometrics Enabled=0` também ficou de fora:
  regra fixa "não mexer em Biometria".
- Prompt 3: entradas que o Windows pode proteger (`Communications\ConfigureChatAutoInstall`, `TaskbarDa` com UCPD)
  são marcadas `Opcional = $true` no `Config.psd1`: são gravadas igual (offline no build funciona), mas o Verificar
  não conta como erro se o Windows bloquear.
- Prompt 3: hypervisor só desliga se nada usar (WSL 2/Plataforma de Máquina Virtual, Hyper-V, Plataforma do
  Hipervisor do Windows, Área Restrita). BitLocker: desliga uma vez no 1º boot; se o Rholow ligar depois, fica.
- Prompt 3: OneDrive: desinstala uma vez por usuário (e de novo depois de atualização grande do Windows); se o
  Rholow instalar de novo por conta própria na mesma versão, fica.
- Modo `avaliacao` do workflow: usa a ISO oficial de avaliação pt-BR da Microsoft só para validar o
  processo; gera Release **rascunho** (apagar depois).

## Estado atual (2026-12-26)
- [x] Prompt 1: scripts do sistema, autounattend, build, workflow, docs.
- [x] ISO do Google Drive liberada como "Qualquer pessoa com o link"; download anônimo conferido (HTTP 206).
- [x] Pasta temporária (DISM/gdown) no disco de trabalho (o C: do runner só tem ~25 GB).
- [x] Prompt 2 escrito: `Componentes.ps1`, `Ajustes.ps1`, `Sessao.ps1`, `Restauracao.ps1`, `AtualizarApps.ps1`,
      `Limpeza.ps1`, `Exportar.ps1`, `Importar.ps1`, `Descoberta.ps1`, `Reaplicar.ps1`, `Tela.ps1`, `ModoXbox.ps1`,
      `RhWinOS.winhance`, `LosslessScaling-Settings.xml`; `Config.psd1`, `PrimeiroBoot`, `Manter`, `Instalar`,
      `Verificar`, `Build-ISO` (.NET 3.5 offline, remoção de recursos, Binary no registro, pasta MinhasConfiguracoes),
      `Resolver-Drivers` (NVIDIA App de reserva) e LEIA-ME atualizados. Sintaxe conferida (0 erros), BOM conferido.
- [x] Validação `fonte=avaliacao` (run 51976496525, código do Prompt 1): **sucesso** de ponta a ponta
      (download, edição, apps removidos, serviços, registro, boot.wim, ESD, oscdimg, partes, Release rascunho).
      ISO de teste 5,99 GB; etapa "Montar a ISO" levou 1h15 (a exportação para ESD sozinha ~55 min por edição).
- [ ] Apagar o Release rascunho `validacao-2` (esta sessão não tem permissão para apagar Releases: apagar pela
      página de Releases do GitHub).
- [x] Revisão do Prompt 2: backup do pendrive copiado já na instalação (o pendrive pode sair no 1º boot),
      código 0x8A150014 da winget não conta como ok, NVIDIA App com opções silenciosas conhecidas, Killer só
      SoftwareComponent, detecção de instalador também em UTF-16.
- [x] Build real `fonte=drive` com o Prompt 2: run 51986103516 (commit 5fe7664) **sucesso** em ~1h24.
      3 edições (Home, Home SL, Pro); .NET 3.5 ligado e StepsRecorder/IE/MathRecognizer removidos nas 3;
      install.esd 5,25 GB. **Release publicado: `v20261226-7`**
      https://github.com/Rholow/RhWinOS/releases/tag/v20261226-7
      ISO `RhWinOS-Generico_20261226.iso` = 6,08 GB (6.524.590.080 bytes), 4 partes, SHA256
      979B8EF77EB4928FDB345B94F8C356C3E87051796508DF7F6C5EA2C7A57E2A82.

- [x] Prompt 3 escrito: conferência com o Optimize/Tweaks do kit (tabela acima). Sintaxe 0 erros, BOM ok,
      `Config.psd1` com 191 registros (0 duplicados), 44 serviços, 23 tarefas.
- [ ] Prompt 3: build real `fonte=drive` e Release novo (em andamento).

## Próximo passo
1. Rholow faz o teste final (`docs/TESTE_FINAL.md`) com o Release novo do Prompt 3.
2. Apagar o rascunho `validacao-2` na página de Releases (esta sessão não pode apagar Releases).
3. Corrigir o que der ❌ no Verificar (mandar `C:\RhWinOS\logs`); cada push no `main` gera um Release novo.

## Histórico
- 2026-12-26: projeto criado do zero (repositório só tinha README).
- 2026-12-26: Prompt 2 — kit AllyOS - PC trazido e adaptado a PC genérico. Release `v20261226-7` (6,08 GB).
- 2026-12-26: Prompt 3 — conferência item por item com o Optimize-AllyOS.ps1 e o Tweaks.ps1 do kit.
