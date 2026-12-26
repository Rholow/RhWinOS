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
- Modo `avaliacao` do workflow: usa a ISO oficial de avaliação pt-BR da Microsoft só para validar o
  processo; gera Release **rascunho** (apagar depois).

## Estado atual (2026-12-26)
- [x] Scripts do sistema, autounattend, build, workflow, docs escritos.
- [x] Sintaxe de todos os `.ps1` conferida com o parser do PowerShell; lógica de escolha de driver
      (Intel/NVIDIA/AMD) e divisão em partes/JUNTAR.bat testadas localmente.
- [ ] **BLOQUEIO:** a ISO no Google Drive **não está pública** (só o dono tem acesso; o link pede login).
      O conector do Drive não tem permissão para mudar isso. O Rholow precisa abrir o arquivo no Drive >
      Compartilhar > Acesso geral > **"Qualquer pessoa com o link"** (Leitor) e rodar o workflow.
- [x] 1ª execução no Actions (push, `fonte=drive`, run 51976438663): ADK/oscdimg instalou, escolheu o D:
      (219,9 GB livres; o C: só tem ~25 GB) e parou no download com a mensagem clara do "Qualquer pessoa com o link".
- [x] Pasta temporária (DISM/gdown) movida para o disco de trabalho (`<trabalho>\temp`), por causa do C: pequeno.
- [ ] Validar o processo inteiro no Actions com `fonte=avaliacao` (run 51976496525, no ramo
      `claude/dreamy-wright-9nq5q2`, em andamento). Depois apagar o Release rascunho `validacao-*`.
- [ ] Rodar com `fonte=drive` e publicar o Release final.

## Próximo passo
1. Acompanhar a validação (run 51976496525), corrigir o que falhar e rodar de novo:
   `gh api -X POST repos/Rholow/RhWinOS/actions/workflows/469370311/dispatches -f ref=claude/dreamy-wright-9nq5q2 -f 'inputs[fonte]=avaliacao'`
2. Quando o link do Drive estiver público: rodar `fonte=drive`, conferir o Release.
3. Rholow faz o teste final (`docs/TESTE_FINAL.md`).

## Histórico
- 2026-12-26: projeto criado do zero (repositório só tinha README).
