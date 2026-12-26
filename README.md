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
- `Verificar RhWinOS` na área de trabalho com ✅/❌ de cada item.

## Gerar a ISO
Push no `main` ou *Actions > Gerar ISO RhWinOS > Run workflow*.
A ISO base (Win11 pt-BR) vem do Google Drive e precisa estar como **"Qualquer pessoa com o link"**.

Documentação: [`docs/PLANO.md`](docs/PLANO.md) · [`docs/TESTE_FINAL.md`](docs/TESTE_FINAL.md) · [`CLAUDE.md`](CLAUDE.md)
