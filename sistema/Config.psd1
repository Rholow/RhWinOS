@{
    # =====================================================================
    # RhWinOS - configuracao unica (usada na montagem da ISO e no PC)
    # Raiz 'HKLM' ou 'HKCU'. Chave sem o prefixo da raiz.
    # Tipo: DWord | String | Remover
    # =====================================================================

    Versao = 'RhWinOS Generico'

    # ---- Item 6: servicos desativados de fabrica ----
    # PorUsuario = servico-modelo por usuario (instancias Nome_xxxxx)
    ServicosDesativar = @(
        @{ Nome = 'SysMain';                Rotulo = 'SysMain' }
        @{ Nome = 'WSearch';                Rotulo = 'Windows Search' }
        @{ Nome = 'Spooler';                Rotulo = 'Spooler de Impressão' }
        @{ Nome = 'PrintWorkflowUserSvc';   Rotulo = 'PrintWorkflowUserSvc'; PorUsuario = $true }
        @{ Nome = 'PrintScanBrokerService'; Rotulo = 'PrintScanBrokerService' }
        @{ Nome = 'TapiSrv';                Rotulo = 'Telefonia' }
        @{ Nome = 'PhoneSvc';               Rotulo = 'Serviço de Telefonia' }
        @{ Nome = 'MessagingService';       Rotulo = 'MessagingService'; PorUsuario = $true }
        @{ Nome = 'OneSyncSvc';             Rotulo = 'OneSyncSvc'; PorUsuario = $true }
        @{ Nome = 'SCardSvr';               Rotulo = 'Cartão Inteligente' }
        @{ Nome = 'SCPolicySvc';            Rotulo = 'Política de Remoção de Cartão Inteligente' }
        @{ Nome = 'DPS';                    Rotulo = 'Serviço de Política de Diagnóstico' }
        @{ Nome = 'WdiServiceHost';         Rotulo = 'Host do Serviço de Diagnóstico' }
        @{ Nome = 'WdiSystemHost';          Rotulo = 'Host do Sistema de Diagnóstico' }
        @{ Nome = 'diagsvc';                Rotulo = 'Diagnostic Execution Service' }
        @{ Nome = 'WerSvc';                 Rotulo = 'Serviço de Relatório de Erros do Windows' }
        @{ Nome = 'Wecsvc';                 Rotulo = 'Coletor de Eventos do Windows' }
        @{ Nome = 'pla';                    Rotulo = 'Logs e Alertas de Desempenho' }
        @{ Nome = 'WinRM';                  Rotulo = 'Windows Remote Management (WinRM)' }
        @{ Nome = 'workfolderssvc';         Rotulo = 'Pastas de Trabalho' }
        @{ Nome = 'lmhosts';                Rotulo = 'Auxiliar NetBIOS de TCP/IP' }
        @{ Nome = 'WalletService';          Rotulo = 'WalletService' }
        @{ Nome = 'WpcMonSvc';              Rotulo = 'Controles dos Pais' }
        @{ Nome = 'lfsvc';                  Rotulo = 'Serviço de Geolocalização' }
        @{ Nome = 'icssvc';                 Rotulo = 'Serviço de Hotspot Móvel do Windows' }
        @{ Nome = 'SensorDataService';      Rotulo = 'Serviço de Dados de Sensor' }
        @{ Nome = 'HvHost';                 Rotulo = 'Serviço de Host HV' }
        @{ Nome = 'vmicvmsession';          Rotulo = 'Serviço Direto do PowerShell do Hyper-V' }
        @{ Nome = 'vmickvpexchange';        Rotulo = 'Hyper-V: Troca de Dados' }
        @{ Nome = 'vmicguestinterface';     Rotulo = 'Hyper-V: Interface de Serviço de Convidado' }
        @{ Nome = 'vmicshutdown';           Rotulo = 'Hyper-V: Desligamento de Convidado' }
        @{ Nome = 'vmicheartbeat';          Rotulo = 'Hyper-V: Pulsação' }
        @{ Nome = 'vmicrdv';                Rotulo = 'Hyper-V: Virtualização de Área de Trabalho Remota' }
        @{ Nome = 'vmictimesync';           Rotulo = 'Hyper-V: Sincronização de Data/Hora' }
        @{ Nome = 'vmicvss';                Rotulo = 'Hyper-V: Solicitante de Cópia de Sombra de Volume' }
        @{ Nome = 'UevAgentService';        Rotulo = 'Virtualização da Experiência do Usuário' }
        @{ Nome = 'AppVClient';             Rotulo = 'Cliente Microsoft App-V (virtualização)' }
        @{ Nome = 'DiagTrack';              Rotulo = 'Telemetria (Experiências do Usuário Conectado)' }
    )

    # Edge Update fica em Manual (nao Desativado)
    ServicosManual = @(
        @{ Nome = 'edgeupdate';  Rotulo = 'Microsoft Edge Update' }
        @{ Nome = 'edgeupdatem'; Rotulo = 'Microsoft Edge Update (m)' }
    )

    # NAO mexer: o Verificar confere que nenhum destes esta Desativado
    ServicosIntocaveis = @(
        @{ Nome = 'XblAuthManager';      Rotulo = 'Xbox Live: Gerenciador de Autenticação' }
        @{ Nome = 'XblGameSave';         Rotulo = 'Xbox Live: Salvamento de Jogos' }
        @{ Nome = 'XboxNetApiSvc';       Rotulo = 'Xbox Live: Rede' }
        @{ Nome = 'XboxGipSvc';          Rotulo = 'Xbox: Acessórios' }
        @{ Nome = 'GamingServices';      Rotulo = 'Gaming Services' }
        @{ Nome = 'GamingServicesNet';   Rotulo = 'Gaming Services (rede)' }
        @{ Nome = 'Audiosrv';            Rotulo = 'Áudio do Windows' }
        @{ Nome = 'AudioEndpointBuilder';Rotulo = 'Construtor de Ponto de Extremidade de Áudio' }
        @{ Nome = 'Dhcp';                Rotulo = 'Cliente DHCP' }
        @{ Nome = 'Dnscache';            Rotulo = 'Cliente DNS' }
        @{ Nome = 'NlaSvc';              Rotulo = 'Reconhecimento de Local de Rede' }
        @{ Nome = 'netprofm';            Rotulo = 'Serviço de Lista de Redes' }
        @{ Nome = 'WlanSvc';             Rotulo = 'Configuração Automática de WLAN (Wi-Fi)' }
        @{ Nome = 'bthserv';             Rotulo = 'Suporte de Bluetooth' }
        @{ Nome = 'BTAGService';         Rotulo = 'Gateway de Áudio Bluetooth' }
        @{ Nome = 'wuauserv';            Rotulo = 'Windows Update' }
        @{ Nome = 'UsoSvc';              Rotulo = 'Orquestrador de Atualizações' }
        @{ Nome = 'WinDefend';           Rotulo = 'Antivírus Microsoft Defender' }
        @{ Nome = 'mpssvc';              Rotulo = 'Firewall do Windows Defender' }
        @{ Nome = 'PlugPlay';            Rotulo = 'Plug and Play' }
        @{ Nome = 'Schedule';            Rotulo = 'Agendador de Tarefas' }
        @{ Nome = 'WbioSrvc';            Rotulo = 'Serviço de Biometria do Windows' }
        @{ Nome = 'LanmanServer';        Rotulo = 'Servidor' }
        @{ Nome = 'LanmanWorkstation';   Rotulo = 'Estação de Trabalho' }
    )

    # ---- Ajustes de registro (itens 2, 3, 8, 9 + instalacao) ----
    Registro = @(
        # Jogo: Agendamento de GPU acelerado por hardware
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\GraphicsDrivers'; Nome = 'HwSchMode'; Tipo = 'DWord'; Valor = 2 }
        # Sem criptografia automatica de dispositivo (BitLocker) - desempenho e seguranca da conta local
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\BitLocker'; Nome = 'PreventDeviceEncryption'; Tipo = 'DWord'; Valor = 1 }
        # Bloqueia instaladores gravados na BIOS (WPBT: Armoury Crate, apps Acer/ASUS)
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\Session Manager'; Nome = 'DisableWpbtExecution'; Tipo = 'DWord'; Valor = 1 }
        # PCs que o Windows 11 recusa (tambem para atualizacoes futuras)
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\Setup\MoSetup'; Nome = 'AllowUpgradesWithUnsupportedTPMOrCPU'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\Setup\LabConfig'; Nome = 'BypassTPMCheck'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\Setup\LabConfig'; Nome = 'BypassSecureBootCheck'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\Setup\LabConfig'; Nome = 'BypassRAMCheck'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\Setup\LabConfig'; Nome = 'BypassCPUCheck'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\Setup\LabConfig'; Nome = 'BypassStorageCheck'; Tipo = 'DWord'; Valor = 1 }

        # Telemetria no minimo
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Nome = 'AllowTelemetry'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Nome = 'DoNotShowFeedbackNotifications'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\DataCollection'; Nome = 'LimitDiagnosticLogCollection'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\DataCollection'; Nome = 'AllowTelemetry'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\SQMClient\Windows'; Nome = 'CEIPEnable'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\AppCompat'; Nome = 'AITEnable'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\Windows Error Reporting'; Nome = 'Disabled'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo'; Nome = 'DisabledByGroupPolicy'; Tipo = 'DWord'; Valor = 1 }
        # Sem apps patrocinados instalados sozinhos
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Nome = 'DisableWindowsConsumerFeatures'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Nome = 'DisableSoftLanding'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Nome = 'DisableCloudOptimizedContent'; Tipo = 'DWord'; Valor = 1 }
        # Pula a tela de privacidade da instalacao
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\OOBE'; Nome = 'DisablePrivacyExperience'; Tipo = 'DWord'; Valor = 1 }
        # Instalacao sem internet / sem conta Microsoft
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE'; Nome = 'BypassNRO'; Tipo = 'DWord'; Valor = 1 }
        # Widgets (noticias) desligados
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Dsh'; Nome = 'AllowNewsAndInterests'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\Windows Chat'; Nome = 'ChatIcon'; Tipo = 'DWord'; Valor = 3 }
        # Edge nao fica rodando no login
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Edge'; Nome = 'StartupBoostEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Edge'; Nome = 'BackgroundModeEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Edge'; Nome = 'HideFirstRunExperience'; Tipo = 'DWord'; Valor = 1 }
        # Scripts locais do RhWinOS podem rodar
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\PowerShell\1\ShellIds\Microsoft.PowerShell'; Nome = 'ExecutionPolicy'; Tipo = 'String'; Valor = 'RemoteSigned' }

        # ---- Usuario (perfil padrao + usuario atual) ----
        # Modo de Jogo ligado
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\GameBar'; Nome = 'AutoGameModeEnabled'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\GameBar'; Nome = 'AllowAutoGameMode'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\GameBar'; Nome = 'ShowStartupPanel'; Tipo = 'DWord'; Valor = 0 }
        # Game DVR / gravacao em segundo plano desligados
        @{ Raiz = 'HKCU'; Chave = 'System\GameConfigStore'; Nome = 'GameDVR_Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\GameDVR'; Nome = 'AppCaptureEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\GameDVR'; Nome = 'HistoricalCaptureEnabled'; Tipo = 'DWord'; Valor = 0 }
        # Taxa de atualizacao variavel + otimizacao de jogos em janela
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\DirectX\UserGpuPreferences'; Nome = 'DirectXUserGlobalSettings'; Tipo = 'String'; Valor = 'VRROptimizeEnable=1;SwapEffectUpgradeEnable=1;' }
        # Modo Xbox: app Xbox como aplicativo inicial (sem marcar o PC como portatil = nao entra sozinho)
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\GamingConfiguration'; Nome = 'GamingHomeApp'; Tipo = 'String'; Valor = 'Microsoft.GamingApp_8wekyb3d8bbwe!Microsoft.Xbox.App' }
        # Privacidade / sugestoes
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo'; Nome = 'Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Privacy'; Nome = 'TailoredExperiencesWithDiagnosticDataEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Siuf\Rules'; Nome = 'NumberOfSIUFInPeriod'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SilentInstalledAppsEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'PreInstalledAppsEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'OemPreInstalledAppsEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SystemPaneSuggestionsEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SoftLandingEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SubscribedContent-310093Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SubscribedContent-338388Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SubscribedContent-338389Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SubscribedContent-353694Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SubscribedContent-353696Enabled'; Tipo = 'DWord'; Valor = 0 }
        # Apps de inicializacao inuteis: sem instalador do OneDrive no login
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Run'; Nome = 'OneDriveSetup'; Tipo = 'Remover' }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Run'; Nome = 'OneDrive'; Tipo = 'Remover' }
    )

    # Apps pre-instalados removidos da imagem (escritorio/empresa/propaganda).
    # Comparacao pelo inicio do nome. Xbox, Loja, Defender e winget ficam.
    AppsRemover = @(
        'Microsoft.MicrosoftOfficeHub'
        'Microsoft.Office.OneNote'
        'Microsoft.OutlookForWindows'
        'microsoft.windowscommunicationsapps'
        'MicrosoftTeams'
        'MSTeams'
        'Microsoft.Todos'
        'Microsoft.PowerAutomateDesktop'
        'Clipchamp.Clipchamp'
        'Microsoft.BingNews'
        'Microsoft.BingWeather'
        'Microsoft.BingSearch'
        'Microsoft.WindowsFeedbackHub'
        'Microsoft.GetHelp'
        'Microsoft.Getstarted'
        'MicrosoftCorporationII.QuickAssist'
        'MicrosoftCorporationII.MicrosoftFamily'
        'Microsoft.People'
        'Microsoft.WindowsMaps'
        'Microsoft.549981C3F5F10'
        'Microsoft.Windows.DevHome'
        'Microsoft.MicrosoftStickyNotes'
        'Microsoft.MicrosoftJournal'
        'Microsoft.Whiteboard'
        'Microsoft.YourPhone'
        'Microsoft.Copilot'
        'Microsoft.LinkedIn'
    )

    # Fabricantes cujos drivers/apps nao podem existir no sistema
    FabricantesProibidos = '(?i)\b(asus|asustek|acer|armoury)\b'
}
