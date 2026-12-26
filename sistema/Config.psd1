@{
    # =====================================================================
    # RhWinOS - configuracao unica (usada na montagem da ISO e no PC)
    # Raiz 'HKLM' ou 'HKCU'. Chave sem o prefixo da raiz.
    # Tipo: DWord | String | Binary (hex sem espacos) | Remover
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
        # Kit AllyOS (Optimize): servicos extras
        @{ Nome = 'dmwappushservice';       Rotulo = 'Roteamento de mensagens WAP Push (telemetria)' }
        @{ Nome = 'MapsBroker';             Rotulo = 'Gerenciador de mapas baixados' }
        @{ Nome = 'RetailDemo';             Rotulo = 'Demonstração de varejo' }
        @{ Nome = 'Fax';                    Rotulo = 'Fax' }
        @{ Nome = 'RemoteRegistry';         Rotulo = 'Registro remoto' }
        @{ Nome = 'WMPNetworkSvc';          Rotulo = 'Compartilhamento de rede do Windows Media Player' }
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

        # ---- Kit AllyOS (Prompt 2): desempenho ----
        # VBS + Integridade de Memoria (HVCI) desligados: 5 a 15% de FPS em varios jogos
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\DeviceGuard'; Nome = 'EnableVirtualizationBasedSecurity'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; Nome = 'Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'; Nome = 'EnableVirtualizationBasedSecurity'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'; Nome = 'HypervisorEnforcedCodeIntegrity'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\Lsa'; Nome = 'LsaCfgFlags'; Tipo = 'DWord'; Valor = 0 }
        # Controle Inteligente de Aplicativos desligado (bloqueia mods, HelixSR, SCSKiller). Defender continua.
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\CI\Policy'; Nome = 'VerifiedAndReputablePolicyState'; Tipo = 'DWord'; Valor = 0 }
        # Fault Tolerant Heap desligado: jogo que travou uma vez nao fica lento para sempre
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\FTH'; Nome = 'Enabled'; Tipo = 'DWord'; Valor = 0 }
        # Cache de shaders protegido da limpeza automatica do Windows (Sensor de Armazenamento / Limpeza de Disco)
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\D3D Shader Cache'; Nome = 'Autorun'; Tipo = 'DWord'; Valor = 0 }
        # Armazenamento reservado liberado (~7 GB)
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows\CurrentVersion\ReserveManager'; Nome = 'ShippedWithReserves'; Tipo = 'DWord'; Valor = 0 }
        # Caminhos longos (mods, jogos com pastas fundas)
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\FileSystem'; Nome = 'LongPathsEnabled'; Tipo = 'DWord'; Valor = 1 }
        # Prioridade de jogos (MMCSS)
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; Nome = 'SystemResponsiveness'; Tipo = 'DWord'; Valor = 10 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'; Nome = 'NetworkThrottlingIndex'; Tipo = 'DWord'; Valor = 10 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; Nome = 'GPU Priority'; Tipo = 'DWord'; Valor = 8 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; Nome = 'Priority'; Tipo = 'DWord'; Valor = 6 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; Nome = 'Scheduling Category'; Tipo = 'String'; Valor = 'High' }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games'; Nome = 'SFIO Priority'; Tipo = 'String'; Valor = 'High' }
        # Sem reinicio surpresa: o Windows Update nunca reinicia entre 8h e 2h, nem com alguem logado
        # (o Windows Update continua ligado e baixando normalmente)
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Nome = 'SetActiveHours'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Nome = 'ActiveHoursStart'; Tipo = 'DWord'; Valor = 8 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'; Nome = 'ActiveHoursEnd'; Tipo = 'DWord'; Valor = 2 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; Nome = 'NoAutoRebootWithLoggedOnUsers'; Tipo = 'DWord'; Valor = 1 }
        # Sensor de Armazenamento do jeito do kit: SEM politica (o usuario pode mudar em Configuracoes);
        # a configuracao semanal fica no HKCU (StoragePolicy, mais abaixo)
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\StorageSense'; Nome = 'AllowStorageSenseGlobal'; Tipo = 'Remover' }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\StorageSense'; Nome = 'ConfigStorageSenseGlobalCadence'; Tipo = 'Remover' }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\StorageSense'; Nome = 'AllowStorageSenseTemporaryFilesCleanup'; Tipo = 'Remover' }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\StorageSense'; Nome = 'ConfigStorageSenseRecycleBinCleanupThreshold'; Tipo = 'Remover' }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\StorageSense'; Nome = 'ConfigStorageSenseDownloadsCleanupThreshold'; Tipo = 'Remover' }
        # Pontos de restauracao: permite criar mais de um por dia (o semanal e o "RhWinOS pronto")
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'; Nome = 'SystemRestorePointCreationFrequency'; Tipo = 'DWord'; Valor = 0 }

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
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\DirectX\UserGpuPreferences'; Nome = 'DirectXUserGlobalSettings'; Tipo = 'String'; Valor = 'SwapEffectUpgradeEnable=1;VRROptimizeEnable=1;' }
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
        # Apps de inicializacao sem atraso
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize'; Nome = 'StartupDelayInMSec'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Serialize'; Nome = 'WaitForIdleState'; Tipo = 'DWord'; Valor = 0 }

        # ---- Kit AllyOS (Prompt 2): tela cheia e animacoes ----
        # Tela cheia vira sem bordas por baixo (otimizacoes de tela cheia LIGADAS: alt-tab rapido, overlays ok)
        @{ Raiz = 'HKCU'; Chave = 'System\GameConfigStore'; Nome = 'GameDVR_FSEBehaviorMode'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'System\GameConfigStore'; Nome = 'GameDVR_HonorUserFSEBehaviorMode'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'System\GameConfigStore'; Nome = 'GameDVR_DXGIHonorFSEWindowsCompatible'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'System\GameConfigStore'; Nome = 'GameDVR_EFSEFeatureFlags'; Tipo = 'DWord'; Valor = 0 }
        # Animacoes de janela desligadas (efeitos visuais "melhor desempenho", mantendo fonte suave,
        # miniaturas, selecao translucida e arrastar janela inteira)
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects'; Nome = 'VisualFXSetting'; Tipo = 'DWord'; Valor = 3 }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Desktop'; Nome = 'UserPreferencesMask'; Tipo = 'Binary'; Valor = '9012038010000000' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Desktop\WindowMetrics'; Nome = 'MinAnimate'; Tipo = 'String'; Valor = '0' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Desktop'; Nome = 'MenuShowDelay'; Tipo = 'String'; Valor = '50' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Desktop'; Nome = 'DragFullWindows'; Tipo = 'String'; Valor = '1' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Desktop'; Nome = 'FontSmoothing'; Tipo = 'String'; Valor = '2' }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'TaskbarAnimations'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'ListviewShadow'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'ListviewAlphaSelect'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'IconsOnly'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\DWM'; Nome = 'EnableAeroPeek'; Tipo = 'DWord'; Valor = 0 }

        # =========== Kit AllyOS (Prompt 3): o que faltava do Tweaks.ps1 ===========
        # Opcional = $true: o Windows pode proteger a chave; o Verificar nao conta como erro
        # Telemetria e privacidade
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\System'; Nome = 'EnableActivityFeed'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\System'; Nome = 'PublishUserActivities'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\System'; Nome = 'UploadUserActivities'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\System'; Nome = 'AllowClipboardHistory'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\System'; Nome = 'AllowCrossDeviceClipboard'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\AppCompat'; Nome = 'DisableInventory'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows\Windows Error Reporting'; Nome = 'Disabled'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\Messaging'; Nome = 'AllowMessageSync'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\SettingSync'; Nome = 'DisableSettingSync'; Tipo = 'DWord'; Valor = 2 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\SettingSync'; Nome = 'DisableSettingSyncUserOverride'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\TabletPC'; Nome = 'PreventHandwritingDataSharing'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\HandwritingErrorReports'; Nome = 'PreventHandwritingErrorReports'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors'; Nome = 'DisableWindowsLocationProvider'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\InputPersonalization'; Nome = 'AllowInputPersonalization'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\WMI\Autologger\AutoLogger-Diagtrack-Listener'; Nome = 'Start'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Policies\Microsoft\Windows\CloudContent'; Nome = 'DisableWindowsSpotlightFeatures'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Policies\Microsoft\Windows\CloudContent'; Nome = 'DisableTailoredExperiencesWithDiagnosticData'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested'; Nome = 'Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Mobility'; Nome = 'OptedIn'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\InputPersonalization'; Nome = 'RestrictImplicitTextCollection'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\InputPersonalization'; Nome = 'RestrictImplicitInkCollection'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Personalization\Settings'; Nome = 'AcceptedPrivacyPolicy'; Tipo = 'DWord'; Valor = 0 }
        # IA (Copilot/Recall), OneDrive, Teams e Edge (o Edge fica instalado)
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot'; Nome = 'TurnOffWindowsCopilot'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Policies\Microsoft\Windows\WindowsCopilot'; Nome = 'TurnOffWindowsCopilot'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Nome = 'DisableAIDataAnalysis'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\WindowsAI'; Nome = 'AllowRecallEnablement'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\CloudContent'; Nome = 'DisableConsumerAccountStateContent'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\OneDrive'; Nome = 'DisableFileSyncNGSC'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Communications'; Nome = 'ConfigureChatAutoInstall'; Tipo = 'DWord'; Valor = 0; Opcional = $true }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Edge'; Nome = 'PersonalizationReportingEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Edge'; Nome = 'DiagnosticData'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Edge'; Nome = 'EdgeShoppingAssistantEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Edge'; Nome = 'HubsSidebarEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\MicrosoftEdge\Main'; Nome = 'AllowPrelaunch'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\MicrosoftEdge\TabPreloader'; Nome = 'AllowTabPreloading'; Tipo = 'DWord'; Valor = 0 }
        # Busca e menu Iniciar sem web/propaganda
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Nome = 'AllowCortana'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Nome = 'DisableWebSearch'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\Windows Search'; Nome = 'ConnectedSearchUseWeb'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Policies\Microsoft\Windows\Explorer'; Nome = 'DisableSearchBoxSuggestions'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'ContentDeliveryAllowed'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'FeatureManagementEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'PreInstalledAppsEverEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'RotatingLockScreenOverlayEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SubscribedContent-338387Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SubscribedContent-338393Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'; Nome = 'SubscribedContent-353698Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement'; Nome = 'ScoobeSystemSettingEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Search'; Nome = 'BingSearchEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\SearchSettings'; Nome = 'IsDynamicSearchBoxEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\SearchSettings'; Nome = 'IsDeviceSearchHistoryEnabled'; Tipo = 'DWord'; Valor = 0 }
        # Visual: tema escuro, sem transparencia, barra de tarefas e Explorer limpos
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Nome = 'AppsUseLightTheme'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Nome = 'SystemUsesLightTheme'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'; Nome = 'EnableTransparency'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'TaskbarDa'; Tipo = 'DWord'; Valor = 0; Opcional = $true }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'ShowTaskViewButton'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'ShowCopilotButton'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'HideFileExt'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'LaunchTo'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'Start_IrisRecommendations'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'Start_AccountNotifications'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'Start_TrackProgs'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'Start_TrackDocs'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'; Nome = 'ShowSyncProviderNotifications'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Search'; Nome = 'SearchboxTaskbarMode'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer'; Nome = 'ShowRecent'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\Explorer'; Nome = 'ShowFrequent'; Tipo = 'DWord'; Valor = 0 }
        # Jogos: prioridade de primeiro plano (0x26)
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\PriorityControl'; Nome = 'Win32PrioritySeparation'; Tipo = 'DWord'; Valor = 38 }
        # VBS completo (Integridade da memoria, Credential Guard, System Guard, Kernel Shadow Stacks)
        # SecureBiometrics fica como esta: regra do Rholow, nao mexer em Biometria
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\DeviceGuard'; Nome = 'RequirePlatformSecurityFeatures'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\DeviceGuard'; Nome = 'Locked'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; Nome = 'WasEnabledBy'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity'; Nome = 'Locked'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\KernelShadowStacks'; Nome = 'Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\CredentialGuard'; Nome = 'Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\SystemGuard'; Nome = 'Enabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'; Nome = 'LsaCfgFlags'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'; Nome = 'ConfigureSystemGuardLaunch'; Tipo = 'DWord'; Valor = 2 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\DeviceGuard'; Nome = 'ConfigureKernelShadowStacksLaunch'; Tipo = 'DWord'; Valor = 0 }
        # Teclado, mouse e desligamento rapido
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Accessibility\StickyKeys'; Nome = 'Flags'; Tipo = 'String'; Valor = '506' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Accessibility\Keyboard Response'; Nome = 'Flags'; Tipo = 'String'; Valor = '122' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Accessibility\ToggleKeys'; Nome = 'Flags'; Tipo = 'String'; Valor = '58' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Mouse'; Nome = 'MouseSpeed'; Tipo = 'String'; Valor = '0' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Mouse'; Nome = 'MouseThreshold1'; Tipo = 'String'; Valor = '0' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Mouse'; Nome = 'MouseThreshold2'; Tipo = 'String'; Valor = '0' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Desktop'; Nome = 'AutoEndTasks'; Tipo = 'String'; Valor = '1' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Desktop'; Nome = 'HungAppTimeout'; Tipo = 'String'; Valor = '2000' }
        @{ Raiz = 'HKCU'; Chave = 'Control Panel\Desktop'; Nome = 'WaitToKillAppTimeout'; Tipo = 'String'; Valor = '2000' }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control'; Nome = 'WaitToKillServiceTimeout'; Tipo = 'String'; Valor = '2000' }
        # Sistema: inicializacao rapida off, assistencia remota off, Otimizacao de Entrega so HTTP
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\Session Manager\Power'; Nome = 'HiberbootEnabled'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SYSTEM\CurrentControlSet\Control\Remote Assistance'; Nome = 'fAllowToGetHelp'; Tipo = 'DWord'; Valor = 0 }
        @{ Raiz = 'HKLM'; Chave = 'SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization'; Nome = 'DODownloadMode'; Tipo = 'DWord'; Valor = 0 }
        # Sensor de Armazenamento semanal: temporarios, lixeira > 30 dias, Downloads NUNCA
        @{ Raiz = 'HKCU'; Chave = 'Software\Policies\Microsoft\Windows\StorageSense'; Nome = 'AllowStorageSenseGlobal'; Tipo = 'Remover' }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'; Nome = '01'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'; Nome = '04'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'; Nome = '08'; Tipo = 'DWord'; Valor = 1 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'; Nome = '256'; Tipo = 'DWord'; Valor = 30 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'; Nome = '2048'; Tipo = 'DWord'; Valor = 7 }
        @{ Raiz = 'HKCU'; Chave = 'Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'; Nome = '32'; Tipo = 'DWord'; Valor = 0 }
    )

    # ---- Kit AllyOS: as 20 tarefas de fundo do Optimize.ps1 + 3 extras do RhWinOS ----
    # (so as tarefas; o servico Agendador de Tarefas continua intocado)
    TarefasDesligar = @(
        '\Microsoft\Windows\Application Experience\Microsoft Compatibility Appraiser'
        '\Microsoft\Windows\Application Experience\ProgramDataUpdater'
        '\Microsoft\Windows\Application Experience\StartupAppTask'
        '\Microsoft\Windows\Application Experience\PcaPatchDbTask'
        '\Microsoft\Windows\Application Experience\MareBackup'
        '\Microsoft\Windows\Customer Experience Improvement Program\Consolidator'
        '\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip'
        '\Microsoft\Windows\Customer Experience Improvement Program\KernelCeipTask'
        '\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector'
        '\Microsoft\Windows\Feedback\Siuf\DmClient'
        '\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload'
        '\Microsoft\Windows\Maps\MapsUpdateTask'
        '\Microsoft\Windows\Maps\MapsToastTask'
        '\Microsoft\Windows\Windows Error Reporting\QueueReporting'
        '\Microsoft\Windows\Autochk\Proxy'
        '\Microsoft\Windows\Device Information\Device'
        '\Microsoft\Windows\Device Information\Device User'
        '\Microsoft\Windows\Power Efficiency Diagnostics\AnalyzeSystem'
        '\Microsoft\Windows\Maintenance\WinSAT'
        '\Microsoft\Windows\DiskFootprint\Diagnostics'
        # extras do RhWinOS (ja estavam desligadas desde o Prompt 2)
        '\Microsoft\Windows\Shell\FamilySafetyMonitor'
        '\Microsoft\Windows\Shell\FamilySafetyRefreshTask'
        '\Microsoft\Windows\PI\Sqm-Tasks'
    )

    # ---- Kit AllyOS (Prompt 2): componentes que os jogos precisam (winget) ----
    # Arquivo = arquivo/pasta que prova que esta instalado (Verificar). .NET 3.5 vem ligado na imagem.
    Componentes = @(
        @{ Id = 'Microsoft.VCRedist.2005.x86';   Nome = 'Visual C++ 2005 (x86)';      Prova = '(?i)Visual C\+\+ 2005 Redistributable$' }
        @{ Id = 'Microsoft.VCRedist.2005.x64';   Nome = 'Visual C++ 2005 (x64)';      Prova = '(?i)Visual C\+\+ 2005 Redistributable \(x64\)' }
        @{ Id = 'Microsoft.VCRedist.2008.x86';   Nome = 'Visual C++ 2008 (x86)';      Prova = '(?i)Visual C\+\+ 2008 Redistributable - x86' }
        @{ Id = 'Microsoft.VCRedist.2008.x64';   Nome = 'Visual C++ 2008 (x64)';      Prova = '(?i)Visual C\+\+ 2008 Redistributable - x64' }
        @{ Id = 'Microsoft.VCRedist.2010.x86';   Nome = 'Visual C++ 2010 (x86)';      Prova = '(?i)Visual C\+\+ 2010 .*x86 Redistributable' }
        @{ Id = 'Microsoft.VCRedist.2010.x64';   Nome = 'Visual C++ 2010 (x64)';      Prova = '(?i)Visual C\+\+ 2010 .*x64 Redistributable' }
        @{ Id = 'Microsoft.VCRedist.2012.x86';   Nome = 'Visual C++ 2012 (x86)';      Prova = '(?i)Visual C\+\+ 2012 Redistributable \(x86\)' }
        @{ Id = 'Microsoft.VCRedist.2012.x64';   Nome = 'Visual C++ 2012 (x64)';      Prova = '(?i)Visual C\+\+ 2012 Redistributable \(x64\)' }
        @{ Id = 'Microsoft.VCRedist.2013.x86';   Nome = 'Visual C++ 2013 (x86)';      Prova = '(?i)Visual C\+\+ 2013 Redistributable \(x86\)' }
        @{ Id = 'Microsoft.VCRedist.2013.x64';   Nome = 'Visual C++ 2013 (x64)';      Prova = '(?i)Visual C\+\+ 2013 Redistributable \(x64\)' }
        @{ Id = 'Microsoft.VCRedist.2015+.x86';  Nome = 'Visual C++ 2015-2022 (x86)'; Prova = '(?i)Visual C\+\+ 20(15|17|19|22).*Redistributable \(x86\)' }
        @{ Id = 'Microsoft.VCRedist.2015+.x64';  Nome = 'Visual C++ 2015-2022 (x64)'; Prova = '(?i)Visual C\+\+ 20(15|17|19|22).*Redistributable \(x64\)' }
        @{ Id = 'Microsoft.DirectX';             Nome = 'DirectX legado (9/10/11)';   Arquivo = 'System32\d3dx9_43.dll' }
        @{ Id = 'Microsoft.XNARedist';           Nome = 'XNA Framework 4.0';          Prova = '(?i)XNA Framework Redistributable' }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.6';  Nome = '.NET 6 (Desktop)';       DotNet = '6' }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.8';  Nome = '.NET 8 (Desktop)';       DotNet = '8' }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.9';  Nome = '.NET 9 (Desktop)';       DotNet = '9' }
        @{ Id = 'Microsoft.DotNet.DesktopRuntime.10'; Nome = '.NET 10 (Desktop)';      DotNet = '10' }
        @{ Id = 'CreativeTechnology.OpenAL';     Nome = 'OpenAL';                     Arquivo = 'System32\OpenAL32.dll' }
        @{ Id = 'Valve.Steam';                   Nome = 'Steam';                      Prova = '(?i)^Steam$' }
        @{ Id = '7zip.7zip';                     Nome = '7-Zip';                      Prova = '(?i)^7-Zip' }
    )

    # Apps da Microsoft Store (winget, fonte msstore). Pacote = nome do pacote Appx (Verificar)
    Loja = @(
        @{ Id = '9MV0B5HZVK9Z'; Nome = 'Xbox';                   Pacote = 'Microsoft.GamingApp' }
        @{ Id = '9MWPM2CQNLHN'; Nome = 'Gaming Services';        Pacote = 'Microsoft.GamingServices' }
        @{ Id = '9WZDNCRD1HKW'; Nome = 'Xbox Identity Provider'; Pacote = 'Microsoft.XboxIdentityProvider' }
        @{ Id = '9NZKPSTSNW4P'; Nome = 'Xbox Game Bar';          Pacote = 'Microsoft.XboxGamingOverlay' }
    )

    # Apps do kit (baixados do site/GitHub oficial no 1o boot). Nunca Winhanced.
    #   Winhance  : otimizador (memstechtips) + configuracao RhWinOS.winhance pronta
    #   HelixSR   : upscaler (ativado por jogo) - placas NVIDIA, AMD ou Intel Arc
    #   SCSKiller : pre-compila shaders - so NVIDIA e AMD (nao suporta Intel)
    #   NvidiaApp : so se tiver placa NVIDIA
    Apps = @{
        Winhance  = @{ Repo = 'memstechtips/Winhance';    Winget = 'memstechtips.Winhance';    Asset = '(?i)winhance.*(installer|setup).*\.exe$' }
        HelixSR   = @{ Repo = 'lonewolf0622/HelixSR';     Winget = '';                         Asset = '(?i)(desktop|setup|install).*\.exe$|helixsr[^/]*\.exe$'; Zip = '(?i)^helixsr-[\d.]+\.zip$' }
        SCSKiller = @{ Repo = 'BlueHeisenberg/SCSKiller'; Winget = 'BlueHeisenberg.SCSKiller'; Asset = '(?i)^scskiller-setup\.exe$'; Zip = '(?i)scskiller-[\d.]+-portable\.zip$' }
    }

    # Pastas de jogos que o Defender nao escaneia (a Steam e procurada tambem nas bibliotecas extras)
    PastasJogos = @(
        '%ProgramFiles(x86)%\Steam\steamapps\common'
        '%ProgramFiles%\Epic Games'
        '%ProgramFiles(x86)%\GOG Galaxy\Games'
        '%ProgramFiles%\EA Games'
        '%ProgramFiles%\Ubisoft\Ubisoft Game Launcher\games'
        '?:\XboxGames'
        '?:\SteamLibrary\steamapps\common'
    )

    # Lossless Scaling (comprado na Steam pelo Rholow): so a configuracao pronta + instalacao 1 clique
    LosslessAppId = 993090

    # Recursos opcionais removidos da imagem (Windows Hello / biometria fica)
    CapacidadesRemover = @(
        'Browser.InternetExplorer'
        'MathRecognizer'
        'Microsoft.Windows.WordPad'
        'App.StepsRecorder'
        'App.Support.QuickAssist'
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
        # do kit AllyOS
        'Microsoft.MicrosoftSolitaireCollection'
        'Microsoft.WindowsAlarms'
        'Microsoft.WindowsSoundRecorder'
        'Microsoft.ZuneMusic'
        'Microsoft.ZuneVideo'
        'Microsoft.Windows.Ai.Copilot.Provider'
        'MicrosoftWindows.Client.WebExperience'
    )

    # Fabricantes cujos drivers/apps nao podem existir no sistema (Acer inclui NitroSense)
    FabricantesProibidos = '(?i)\b(asus|asustek|acer|armoury|nitrosense)\b'

    # Pacote Killer (servicos, Control Center, Intelligence Center): fora. O driver do Wi-Fi/cabo fica.
    KillerServicos = @('Killer Network Service', 'Killer Analytics Service', 'KNDBWM', 'KAPSService', 'KillerSmartphoneSignalService', 'Killer Wifi Optimization Service')
    KillerProibido = '(?i)rivet ?networks|\bkiller\b.*\b(network|networking|control center|intelligence center|performance suite|analytics|smart ?ap|dashboard|wireless|ethernet|xtend)\b'
}
