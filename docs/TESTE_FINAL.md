# Teste final no notebook (feito pelo Rholow)

Este é o **único** teste: o sistema completo, do download ao primeiro jogo.
Marque cada item. Se algo der ❌, anote o item e mande o arquivo
`C:\RhWinOS\logs\Verificar-AAAAMMDD-HHMM.txt` (e os outros logs da pasta).

## A. Release e pendrive
- [ ] O Release tem `RhWinOS.iso.001`, `.002`, … + `JUNTAR.bat` + `LEIA-ME.txt` + `SHA256SUMS.txt`.
- [ ] `JUNTAR.bat` termina com **"OK! SHA256 confere"** e cria `RhWinOS-Generico_AAAAMMDD.iso`.
- [ ] Rufus: GPT + UEFI, janela *Customize Windows installation* com **tudo desmarcado**, termina em PRONTO.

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
- [ ] Instala o **app Xbox** e o **Gaming Services** (winget).
- [ ] No fim pergunta se pode reiniciar.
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
- [ ] Reiniciar 2 vezes: tudo continua ✅ no Verificar.
