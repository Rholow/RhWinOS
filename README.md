# RhWinOS

Windows 11 pt-BR x64 para **jogos** em qualquer PC (notebook ou desktop) com
Intel HD/Iris/Arc, AMD Radeon ou NVIDIA. É o AllyOS para PC genérico.

A ISO é montada **inteira no GitHub Actions** (`.github/workflows/build-iso.yml`) e publicada
em [Releases](../../releases) dividida em partes de 1,9 GB, com `JUNTAR.bat` e `LEIA-ME.txt`.

## O que vem pronto
- Instalação automática: pt-BR, teclado ABNT2, fuso de Brasília, conta local (sem conta Microsoft),
  sem telas de privacidade, funciona em PC sem TPM / Secure Boot / CPU suportada / RAM mínima.
- Sem Winhanced. Sem nada da ASUS ou da Acer.
- Driver oficial da placa de vídeo baixado sozinho no 1º boot pelo ID do hardware (Intel, AMD, NVIDIA).
- SysMain e serviços inúteis para jogo desativados; Edge Update em Manual.
- Energia: processador no máximo 90% (tomada e bateria) em todos os planos, Alto desempenho ativo.
- Modo de Jogo, Agendamento de GPU, VRR ligados; Game DVR desligado; telemetria mínima.
- App Xbox + Gaming Services (winget) e Modo Xbox com o app Xbox como inicial (sem entrar sozinho).
- Tudo do kit AllyOS - PC, adaptado a PC genérico:
  - componentes dos jogos: Visual C++ 2005-2022, DirectX legado, .NET 3.5/6/8/9/10, XNA, OpenAL, Steam na bandeja;
  - VBS/HVCI, Controle Inteligente de Aplicativos e FTH desligados; Defender sem escanear pastas de jogos e com ~20% de CPU;
    tela cheia sem bordas otimizada, VRR, cache de shaders protegido, animações off, 23 tarefas de fundo off, TRIM,
    WinSxS limpo, armazenamento reservado off;
  - tudo do `Optimize-AllyOS.ps1` e do `Tweaks.ps1` (conferido item por item): telemetria, Copilot/Recall e OneDrive fora,
    busca sem Bing, tema escuro, barra de tarefas e Explorer limpos, prioridade de jogos, VBS completo, teclas de aderência
    e aceleração do mouse desligadas, inicialização rápida off, NTFS sem "último acesso", svchost pela RAM, hypervisor
    off (se nada usa), BitLocker off, Defender sem steamapps/XboxGames/caches de shader;
  - tela na maior taxa de atualização; jogos na placa dedicada quando há duas;
  - Winhance (+ `RhWinOS.winhance` revisado), HelixSR, SCSKiller (onde a placa suporta), Lossless Scaling com alvo = Hz da tela,
    NVIDIA App só com NVIDIA;
  - ponto de restauração no fim do 1º boot e semanal, atualização semanal dos apps na tomada, limpeza semanal do SSD,
    sem reinício do Windows Update entre 8h e 2h, otimizações reaplicadas depois de atualização grande;
  - pasta **RhWinOS - Ajustes** com os atalhos do kit; backup **MinhasConfiguracoes** restaurado sozinho do pendrive.
- `Verificar RhWinOS` na área de trabalho com ✅/❌ de cada item.

## Gerar a ISO
Push no `main` ou *Actions > Gerar ISO RhWinOS > Run workflow*.
A ISO base (Win11 pt-BR) vem do Google Drive e precisa estar como **"Qualquer pessoa com o link"**.

Documentação: [`docs/PLANO.md`](docs/PLANO.md) · [`docs/TESTE_FINAL.md`](docs/TESTE_FINAL.md) · [`CLAUDE.md`](CLAUDE.md)
