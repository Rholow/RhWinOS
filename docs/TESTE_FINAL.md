# Teste final no notebook (feito pelo Rholow)

Este é o **único** teste: o sistema completo, do download ao primeiro jogo.
Marque cada item. Se algo der ❌, anote o item e mande o arquivo
`C:\RhWinOS\logs\Verificar-AAAAMMDD-HHMM.txt` (e os outros logs da pasta).

## A. Release e pendrive
- [ ] O Release tem `RhWinOS.iso.001`, `.002`, … + `JUNTAR.bat` + `LEIA-ME.txt` + `SHA256SUMS.txt`.
- [ ] `JUNTAR.bat` termina com **"OK! SHA256 confere"** e cria `RhWinOS-Generico_AAAAMMDD.iso`.
- [ ] Rufus: GPT + UEFI, janela *Customize Windows installation* com **tudo desmarcado**, termina em PRONTO.
- [ ] (Opcional) backup do AllyOS/RhWinOS copiado para a pasta `MinhasConfiguracoes` do pendrive.

## B. Instalação (item 1)
- [ ] O pendrive dá boot (UEFI).
- [ ] Instalação já em **português**, sem perguntar idioma/teclado.
- [ ] Não pede **conta Microsoft** nem conexão com a internet.
- [ ] Não aparecem as **telas de privacidade**.
- [ ] Só aparece a escolha do disco (e, em PC sem chave na BIOS, a edição).
- [ ] Entra sozinho na conta local **Jogador**.
- [ ] (Se tiver um PC sem TPM 2.0/Secure Boot/CPU suportada) a instalação passa sem o aviso de requisitos.

## C. 1º boot
- [ ] Abre sozinha a janela **"RhWinOS - preparando o sistema"**.
- [ ] Sem internet: ela avisa e, no próximo login com internet, tenta de novo.
- [ ] Com internet: baixa e instala o **driver oficial da placa de vídeo** (Intel / AMD / NVIDIA).
- [ ] Instala o **app Xbox**, **Gaming Services**, **Xbox Identity Provider** e **Game Bar**.
- [ ] Instala VC++ 2005-2022, DirectX, .NET 6/8/9/10, XNA, OpenAL, Steam (abre na bandeja) e 7-Zip.
- [ ] Instala Winhance; HelixSR e SCSKiller (placa NVIDIA/AMD; HelixSR também Intel Arc); NVIDIA App só com NVIDIA.
- [ ] Se havia .zip em `MinhasConfiguracoes`: Wi-Fi, Lossless, apps, placa por jogo e papel de parede voltam.
- [ ] A tela não apaga durante o 1º boot.
- [ ] No fim cria o ponto de restauração **"RhWinOS pronto (tudo configurado)"** e pergunta se pode reiniciar.
- [ ] Em nenhum momento aparece/baixa **Winhanced**.
- [ ] Nenhum app/driver da **ASUS** ou **Acer** aparece (Armoury Crate, ASUS System Analysis,
      ASUS System Diagnosis, MyASUS, Acer Care Center…), nem depois de algumas horas com Windows Update.

## D. Verificar RhWinOS (área de trabalho)
Abra **Verificar RhWinOS**. Tudo deve sair ✅:
- [ ] 1. Instalação: pt-BR, teclado ABNT2, fuso de Brasília, conta local, privacidade pulada, liberação de PC recusado.
- [ ] 2. Winhanced não instalado.
- [ ] 3. Nada de ASUS/Acer (apps, serviços, programas, drivers) e WPBT bloqueado.
- [ ] 4. Placa(s) de vídeo com driver da Intel/AMD/NVIDIA (não "Microsoft Basic Display").
- [ ] 5. SysMain parado e Desativado.
- [ ] 6. Serviços da lista desativados; Edge Update em Manual; serviços intocáveis (Xbox, áudio, rede, Bluetooth,
      Windows Update, Defender, PnP, Agendador, Biometria, Servidor, Estação de trabalho) **não** desativados.
- [ ] 7. "Estado máximo do processador" 90% (tomada e bateria) em todos os planos; plano ativo = **Alto desempenho**.
- [ ] 8. Modo de Jogo ligado, Agendamento de GPU ligado, VRR ligado, Game DVR desligado, inicialização limpa, telemetria mínima.
- [ ] 9. App Xbox e Gaming Services instalados; Modo Xbox com o app Xbox como aplicativo inicial e sem entrar sozinho.
- [ ] 10. **Microsoft Defender ✅** (ligado com proteção em tempo real).
- [ ] 11. Componentes dos jogos todos ✅ (.NET 3.5 incluído; Steam na bandeja).
- [ ] 12. Xbox Identity Provider e Game Bar.
- [ ] 13. Desempenho: VBS/HVCI, Controle Inteligente de Aplicativos, FTH desligados; tela cheia sem bordas; cache de
      shaders protegido; animações off; tarefas de fundo off; TRIM; armazenamento reservado off; WinSxS; Defender sem
      pastas de jogos e ~20% CPU; MMCSS; caminhos longos; inicialização sem atraso.
- [ ] 14. Tela na maior taxa (Hz); jogos na placa dedicada (se tiver duas placas).
- [ ] 15. Winhance + RhWinOS.winhance; HelixSR / SCSKiller / NVIDIA App conforme a placa; Lossless configurado.
- [ ] 16. Tarefas de manutenção, ponto de restauração, Windows Update sem reiniciar 8h-2h, Sensor de Armazenamento,
      pasta "RhWinOS - Ajustes", atalho "Reaplicar otimizações", MinhasConfiguracoes conferida.
- [ ] 17. Sem serviços do Killer.
- [ ] 18. Optimize/Tweaks do kit: "Registro do kit X de X"; Recall removido; OneDrive desinstalado; NTFS sem
      "último acesso" e sem 8.3; svchost conforme a RAM; hypervisor desligado (ou "fica ligado" se usar WSL 2/Hyper-V);
      BitLocker desligado; prioridade 0x26; inicialização rápida desligada.

## E. Conferência manual rápida
- [ ] Painel de Controle > Opções de Energia > Alterar configurações avançadas >
      Gerenciamento de energia do processador > Estado máximo = **90%** (bateria e tomada).
- [ ] `services.msc`: SysMain = Desativado; Microsoft Edge Update = Manual.
- [ ] Configurações > Jogos > Modo de Jogo = Ativado; Capturas > gravação em segundo plano = desativada.
- [ ] Configurações > Sistema > Tela > Elementos gráficos: Agendamento de GPU e Taxa de atualização variável ativados.
- [ ] Configurações > Jogos > Modo Xbox / Experiência em tela inteira (se existir): app inicial = Xbox,
      e o PC liga na **área de trabalho**.
- [ ] Segurança do Windows: Proteção contra vírus e ameaças = ativa.
- [ ] Wi-Fi, áudio e Bluetooth funcionando.
- [ ] App Xbox abre, entra na conta Xbox e um jogo do Game Pass instala e abre.
- [ ] Steam: depois do login, abre a instalação do **Lossless Scaling** (1 clique); no Lossless, alvo = Hz da tela.
- [ ] Winhance: Importar configuração > `RhWinOS.winhance` (pasta "RhWinOS - Ajustes") > Aplicar. Depois disso o
      Verificar continua ✅ (SysMain desativado, energia 90%, Xbox/Store/Edge presentes, boot na área de trabalho).
- [ ] Cada atalho da pasta **RhWinOS - Ajustes** abre e funciona (Exportar cria o .zip em Documentos\RhWinOS-Backup).
- [ ] Notebook com duas placas: um jogo da Steam roda na placa dedicada (Configurações > Tela > Elementos gráficos).
- [ ] Tema escuro, sem transparência; barra de tarefas sem Visão de Tarefas/Widgets/Copilot; busca sem Bing/web;
      Explorer abre em "Este Computador" mostrando extensões; Iniciar sem recomendações.
- [ ] Teclas de aderência não abrem ao apertar Shift 5 vezes; mouse sem aceleração.
- [ ] Configurações > Sistema > Armazenamento > Sensor de Armazenamento: ligado, semanal, lixeira 30 dias,
      Downloads "Nunca" (dá para mudar).
- [ ] Reiniciar 2 vezes: tudo continua ✅ no Verificar.
