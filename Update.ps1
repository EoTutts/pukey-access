param(
    [string]$GameRoot,
    [switch]$InGame,
    [switch]$English,
    [switch]$ForInstaller,
    [ValidateSet('pt', 'en', 'es', 'es-419', 'fr', 'tr', 'de', 'it', 'pl', 'ru', 'ja', 'ko', 'th', 'zh-CN', 'zh-TW')][string]$Language,
    [string]$CheckResultPath,
    [ValidatePattern('^[0-9]+\.[0-9]+\.[0-9]+$')][string]$ApprovedVersion
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$repository = 'EoTutts/pukey-access'
$assetName = 'PukeyAccess-Windows-x64.zip'
$gameName = 'PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping'
$installer = Join-Path $PSScriptRoot 'Install.ps1'
$work = $null
$restart = $false
$exitCode = 0
$lock = [Threading.Mutex]::new($false, 'Local\PukeyAccess-Updater')
$ownsLock = $false
if (-not $Language) { $Language = if ($English) { 'en' } else { 'pt' } }
$English = $Language -ne 'pt'

$localized = @{
    'An update check is already in progress.' = @('Ya hay una búsqueda de actualizaciones en curso.', 'Une recherche de mises à jour est déjà en cours.', 'Bir güncelleme denetimi zaten devam ediyor.')
    'Could not find the game window.' = @('No se encontró la ventana del juego.', 'Impossible de trouver la fenêtre du jeu.', 'Oyun penceresi bulunamadı.')
    'The GitHub release has an invalid version.' = @('La versión publicada en GitHub no es válida.', 'La version publiée sur GitHub est invalide.', 'GitHub sürümü geçersiz.')
    'The release does not contain a package with a verifiable SHA-256 digest.' = @('La versión no contiene un paquete con SHA-256 verificable.', 'La version ne contient aucun paquet avec une empreinte SHA-256 vérifiable.', 'Sürüm doğrulanabilir SHA-256 özetine sahip bir paket içermiyor.')
    'The download URL or package size is invalid.' = @('La dirección de descarga o el tamaño del paquete no es válido.', "L’adresse de téléchargement ou la taille du paquet est invalide.", 'İndirme adresi veya paket boyutu geçersiz.')
    'The download exceeded the published size.' = @('La descarga superó el tamaño publicado.', 'Le téléchargement a dépassé la taille publiée.', 'İndirme yayımlanan boyutu aştı.')
    'The downloaded package does not match the published file.' = @('El paquete descargado no coincide con el archivo publicado.', 'Le paquet téléchargé ne correspond pas au fichier publié.', 'İndirilen paket yayımlanan dosyayla eşleşmiyor.')
    'The extracted package exceeds the size limit.' = @('El paquete extraído supera el límite de tamaño.', 'Le paquet extrait dépasse la taille maximale.', 'Çıkarılan paket boyut sınırını aşıyor.')
    'The package version does not match the release.' = @('La versión del paquete no coincide con la publicada.', 'La version du paquet ne correspond pas à la version publiée.', 'Paket sürümü yayımlanan sürümle eşleşmiyor.')
    'The game did not exit normally. Close it and run the installer.' = @('El juego no se cerró normalmente. Ciérralo y ejecuta el instalador.', "Le jeu ne s’est pas fermé normalement. Fermez-le et lancez l’installateur.", 'Oyun normal şekilde kapanmadı. Oyunu kapatıp yükleyiciyi çalıştırın.')
    'The NVDA bridge is still running.' = @('El puente de NVDA sigue ejecutándose.', "Le pont NVDA est toujours en cours d’exécution.", 'NVDA köprüsü hâlâ çalışıyor.')
    'Pukey Access could not update.' = @('No se pudo actualizar Pukey Access.', 'Impossible de mettre à jour Pukey Access.', 'Pukey Access güncellenemedi.')
    'The update must be confirmed in the game. Check for updates again.' = @('Debes confirmar la actualización en el juego. Vuelve a buscar actualizaciones.', 'Vous devez confirmer la mise à jour dans le jeu. Recherchez à nouveau les mises à jour.', 'Güncelleme oyun içinde onaylanmalıdır. Güncellemeleri yeniden denetleyin.')
    'Pukey Access {0} is up to date.' = @('Pukey Access {0} está actualizado.', 'Pukey Access {0} est à jour.', 'Pukey Access {0} güncel.')
    'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = @('Pukey Access {0} está instalado. Abre el juego en Steam con NVDA activo.', 'Pukey Access {0} est installé. Lancez le jeu dans Steam avec NVDA actif.', 'Pukey Access {0} kuruldu. NVDA çalışırken oyunu Steam üzerinden açın.')
    'Missing file in the package: {0}' = @('Falta un archivo en el paquete: {0}', 'Fichier manquant dans le paquet : {0}', 'Pakette eksik dosya: {0}')
}
$languageIndex = @{ es = 0; fr = 1; tr = 2 }
$extendedLocalized = @{
    'de' = @{
        'Downloading the mod package...' = 'Mod-Paket wird heruntergeladen…'
        'The download exceeded the published size.' = 'Der Download überschreitet die veröffentlichte Größe.'
        'Locating the game...' = 'Spiel wird gesucht…'
        'An update check is already in progress.' = 'Eine Update-Suche läuft bereits.'
        'Could not find the game window.' = 'Das Spielfenster wurde nicht gefunden.'
        'Close the game before installing or updating the mod.' = 'Schließe das Spiel, bevor du die Mod installierst oder aktualisierst.'
        'Checking GitHub for the latest Pukey Access release...' = 'Suche auf GitHub nach der neuesten Pukey Access-Version…'
        'Checking the latest release...' = 'Neueste Version wird gesucht…'
        'The GitHub release has an invalid version.' = 'Die GitHub-Veröffentlichung hat eine ungültige Version.'
        'The mod is up to date.' = 'Die Mod ist aktuell.'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0} ist aktuell.'
        'The release does not contain a package with a verifiable SHA-256 digest.' = 'Die Version enthält kein Paket mit überprüfbarer SHA-256-Prüfsumme.'
        'The download URL or package size is invalid.' = 'Die Download-Adresse oder Paketgröße ist ungültig.'
        'The update must be confirmed in the game. Check for updates again.' = 'Das Update muss im Spiel bestätigt werden. Suche erneut nach Updates.'
        'Verifying the package...' = 'Paket wird überprüft…'
        'The downloaded package does not match the published file.' = 'Das heruntergeladene Paket entspricht nicht der veröffentlichten Datei.'
        'Missing file in the package: {0}' = 'Datei fehlt im Paket: {0}'
        'The extracted package exceeds the size limit.' = 'Das entpackte Paket überschreitet die Größenbegrenzung.'
        'Extracting files...' = 'Dateien werden entpackt…'
        'The package version does not match the release.' = 'Die Paketversion entspricht nicht der veröffentlichten Version.'
        'The game did not exit normally. Close it and run the installer.' = 'Das Spiel wurde nicht normal beendet. Schließe es und führe das Installationsprogramm aus.'
        'The NVDA bridge is still running.' = 'Die NVDA-Brücke läuft noch.'
        'Installing mod files...' = 'Mod-Dateien werden installiert…'
        'Installation complete.' = 'Installation abgeschlossen.'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'Pukey Access {0} ist installiert. Starte das Spiel in Steam mit laufendem NVDA.'
        'Pukey Access could not update.' = 'Pukey Access konnte nicht aktualisiert werden.'
    }
    'it' = @{
        'Downloading the mod package...' = 'Download del pacchetto della mod…'
        'The download exceeded the published size.' = 'Il download supera la dimensione pubblicata.'
        'Locating the game...' = 'Ricerca del gioco…'
        'An update check is already in progress.' = 'È già in corso un controllo degli aggiornamenti.'
        'Could not find the game window.' = 'Impossibile trovare la finestra del gioco.'
        'Close the game before installing or updating the mod.' = 'Chiudi il gioco prima di installare o aggiornare la mod.'
        'Checking GitHub for the latest Pukey Access release...' = 'Ricerca dell''ultima versione di Pukey Access su GitHub…'
        'Checking the latest release...' = 'Ricerca dell''ultima versione…'
        'The GitHub release has an invalid version.' = 'La versione su GitHub non è valida.'
        'The mod is up to date.' = 'La mod è aggiornata.'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0} è aggiornato.'
        'The release does not contain a package with a verifiable SHA-256 digest.' = 'La versione non contiene un pacchetto con checksum SHA-256 verificabile.'
        'The download URL or package size is invalid.' = 'L''URL di download o la dimensione del pacchetto non è valida.'
        'The update must be confirmed in the game. Check for updates again.' = 'L''aggiornamento va confermato nel gioco. Controlla di nuovo gli aggiornamenti.'
        'Verifying the package...' = 'Verifica del pacchetto…'
        'The downloaded package does not match the published file.' = 'Il pacchetto scaricato non corrisponde al file pubblicato.'
        'Missing file in the package: {0}' = 'File mancante nel pacchetto: {0}'
        'The extracted package exceeds the size limit.' = 'Il pacchetto estratto supera il limite di dimensione.'
        'Extracting files...' = 'Estrazione dei file…'
        'The package version does not match the release.' = 'La versione del pacchetto non corrisponde a quella pubblicata.'
        'The game did not exit normally. Close it and run the installer.' = 'Il gioco non si è chiuso normalmente. Chiudilo e avvia il programma di installazione.'
        'The NVDA bridge is still running.' = 'Il bridge NVDA è ancora in esecuzione.'
        'Installing mod files...' = 'Installazione dei file della mod…'
        'Installation complete.' = 'Installazione completata.'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'Pukey Access {0} è installato. Avvia il gioco da Steam con NVDA attivo.'
        'Pukey Access could not update.' = 'Impossibile aggiornare Pukey Access.'
    }
    'pl' = @{
        'Downloading the mod package...' = 'Pobieranie pakietu moda…'
        'The download exceeded the published size.' = 'Pobrany plik przekracza opublikowany rozmiar.'
        'Locating the game...' = 'Szukanie gry…'
        'An update check is already in progress.' = 'Trwa już sprawdzanie aktualizacji.'
        'Could not find the game window.' = 'Nie znaleziono okna gry.'
        'Close the game before installing or updating the mod.' = 'Zamknij grę przed instalacją lub aktualizacją moda.'
        'Checking GitHub for the latest Pukey Access release...' = 'Szukanie najnowszej wersji Pukey Access na GitHub…'
        'Checking the latest release...' = 'Sprawdzanie najnowszej wersji…'
        'The GitHub release has an invalid version.' = 'Wydanie GitHub ma nieprawidłową wersję.'
        'The mod is up to date.' = 'Mod jest aktualny.'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0} jest aktualny.'
        'The release does not contain a package with a verifiable SHA-256 digest.' = 'Wydanie nie zawiera pakietu z weryfikowalną sumą SHA-256.'
        'The download URL or package size is invalid.' = 'Adres pobierania lub rozmiar pakietu jest nieprawidłowy.'
        'The update must be confirmed in the game. Check for updates again.' = 'Aktualizację należy potwierdzić w grze. Sprawdź aktualizacje ponownie.'
        'Verifying the package...' = 'Weryfikacja pakietu…'
        'The downloaded package does not match the published file.' = 'Pobrany pakiet nie odpowiada opublikowanemu plikowi.'
        'Missing file in the package: {0}' = 'Brak pliku w pakiecie: {0}'
        'The extracted package exceeds the size limit.' = 'Rozpakowany pakiet przekracza limit rozmiaru.'
        'Extracting files...' = 'Rozpakowywanie plików…'
        'The package version does not match the release.' = 'Wersja pakietu nie odpowiada wydaniu.'
        'The game did not exit normally. Close it and run the installer.' = 'Gra nie została prawidłowo zamknięta. Zamknij ją i uruchom instalator.'
        'The NVDA bridge is still running.' = 'Most NVDA nadal działa.'
        'Installing mod files...' = 'Instalowanie plików moda…'
        'Installation complete.' = 'Instalacja zakończona.'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'Pukey Access {0} jest zainstalowany. Uruchom grę ze Steam z włączonym NVDA.'
        'Pukey Access could not update.' = 'Nie udało się zaktualizować Pukey Access.'
    }
    'ru' = @{
        'Downloading the mod package...' = 'Загрузка пакета мода…'
        'The download exceeded the published size.' = 'Размер загрузки превысил опубликованный размер.'
        'Locating the game...' = 'Поиск игры…'
        'An update check is already in progress.' = 'Проверка обновлений уже выполняется.'
        'Could not find the game window.' = 'Не удалось найти окно игры.'
        'Close the game before installing or updating the mod.' = 'Закройте игру перед установкой или обновлением мода.'
        'Checking GitHub for the latest Pukey Access release...' = 'Поиск последней версии Pukey Access на GitHub…'
        'Checking the latest release...' = 'Проверка последней версии…'
        'The GitHub release has an invalid version.' = 'Версия релиза GitHub недействительна.'
        'The mod is up to date.' = 'Мод обновлён до актуальной версии.'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0} обновлён до актуальной версии.'
        'The release does not contain a package with a verifiable SHA-256 digest.' = 'Релиз не содержит пакет с проверяемой суммой SHA-256.'
        'The download URL or package size is invalid.' = 'Адрес загрузки или размер пакета недействителен.'
        'The update must be confirmed in the game. Check for updates again.' = 'Обновление необходимо подтвердить в игре. Проверьте обновления снова.'
        'Verifying the package...' = 'Проверка пакета…'
        'The downloaded package does not match the published file.' = 'Загруженный пакет не соответствует опубликованному файлу.'
        'Missing file in the package: {0}' = 'В пакете отсутствует файл: {0}'
        'The extracted package exceeds the size limit.' = 'Распакованный пакет превышает допустимый размер.'
        'Extracting files...' = 'Распаковка файлов…'
        'The package version does not match the release.' = 'Версия пакета не соответствует релизу.'
        'The game did not exit normally. Close it and run the installer.' = 'Игра не закрылась нормально. Закройте её и запустите установщик.'
        'The NVDA bridge is still running.' = 'Мост NVDA всё ещё работает.'
        'Installing mod files...' = 'Установка файлов мода…'
        'Installation complete.' = 'Установка завершена.'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'Pukey Access {0} установлен. Запустите игру из Steam с работающим NVDA.'
        'Pukey Access could not update.' = 'Не удалось обновить Pukey Access.'
    }
    'zh-CN' = @{
        'Downloading the mod package...' = '正在下载模组包…'
        'The download exceeded the published size.' = '下载大小超过公布的大小。'
        'Locating the game...' = '正在查找游戏…'
        'An update check is already in progress.' = '正在检查更新。'
        'Could not find the game window.' = '无法找到游戏窗口。'
        'Close the game before installing or updating the mod.' = '请在安装或更新模组前关闭游戏。'
        'Checking GitHub for the latest Pukey Access release...' = '正在 GitHub 上检查 Pukey Access 的最新版本…'
        'Checking the latest release...' = '正在检查最新版本…'
        'The GitHub release has an invalid version.' = 'GitHub 发布版本无效。'
        'The mod is up to date.' = '模组已是最新版本。'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0} 已是最新版本。'
        'The release does not contain a package with a verifiable SHA-256 digest.' = '此版本不包含带有可验证 SHA-256 校验值的包。'
        'The download URL or package size is invalid.' = '下载地址或包大小无效。'
        'The update must be confirmed in the game. Check for updates again.' = '请在游戏内确认更新。请重新检查更新。'
        'Verifying the package...' = '正在验证更新包…'
        'The downloaded package does not match the published file.' = '下载的包与发布文件不一致。'
        'Missing file in the package: {0}' = '包内缺少文件：{0}'
        'The extracted package exceeds the size limit.' = '解压后的包超过大小限制。'
        'Extracting files...' = '正在解压文件…'
        'The package version does not match the release.' = '包版本与发布版本不一致。'
        'The game did not exit normally. Close it and run the installer.' = '游戏未正常退出。请关闭游戏并运行安装程序。'
        'The NVDA bridge is still running.' = 'NVDA 桥接程序仍在运行。'
        'Installing mod files...' = '正在安装模组文件…'
        'Installation complete.' = '安装完成。'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'Pukey Access {0} 已安装。请保持 NVDA 运行并从 Steam 启动游戏。'
        'Pukey Access could not update.' = '无法更新 Pukey Access。'
    }
    'ja' = @{
        'Downloading the mod package...' = 'MODパッケージをダウンロード中…'
        'The download exceeded the published size.' = 'ダウンロードが公開サイズを超えました。'
        'Locating the game...' = 'ゲームを検索中…'
        'An update check is already in progress.' = 'すでに更新を確認中です。'
        'Could not find the game window.' = 'ゲームウィンドウが見つかりません。'
        'Close the game before installing or updating the mod.' = 'MODのインストールや更新前にゲームを終了してください。'
        'Checking GitHub for the latest Pukey Access release...' = 'GitHub で Pukey Access の最新リリースを確認中…'
        'Checking the latest release...' = '最新リリースを確認中…'
        'The GitHub release has an invalid version.' = 'GitHub リリースのバージョンが無効です。'
        'The mod is up to date.' = 'MODは最新です。'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0} は最新です。'
        'The release does not contain a package with a verifiable SHA-256 digest.' = 'リリースには検証可能な SHA-256 チェックサムのあるパッケージがありません。'
        'The download URL or package size is invalid.' = 'ダウンロード URL またはパッケージサイズが無効です。'
        'The update must be confirmed in the game. Check for updates again.' = 'ゲーム内で更新を確認する必要があります。再度更新を確認してください。'
        'Verifying the package...' = 'パッケージを検証中…'
        'The downloaded package does not match the published file.' = 'ダウンロードしたパッケージが公開ファイルと一致しません。'
        'Missing file in the package: {0}' = 'パッケージにファイルがありません：{0}'
        'The extracted package exceeds the size limit.' = '展開したパッケージがサイズ制限を超えています。'
        'Extracting files...' = 'ファイルを展開中…'
        'The package version does not match the release.' = 'パッケージのバージョンがリリースと一致しません。'
        'The game did not exit normally. Close it and run the installer.' = 'ゲームが正常に終了しませんでした。ゲームを閉じてインストーラーを実行してください。'
        'The NVDA bridge is still running.' = 'NVDA ブリッジがまだ実行中です。'
        'Installing mod files...' = 'MODファイルをインストール中…'
        'Installation complete.' = 'インストール完了。'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'Pukey Access {0} をインストールしました。NVDA を起動した状態で Steam からゲームを開いてください。'
        'Pukey Access could not update.' = 'Pukey Access を更新できませんでした。'
    }
    'ko' = @{
        'Downloading the mod package...' = '모드 패키지 다운로드 중…'
        'The download exceeded the published size.' = '다운로드가 공개된 크기를 초과했습니다.'
        'Locating the game...' = '게임 찾는 중…'
        'An update check is already in progress.' = '이미 업데이트를 확인 중입니다.'
        'Could not find the game window.' = '게임 창을 찾을 수 없습니다.'
        'Close the game before installing or updating the mod.' = '모드를 설치하거나 업데이트하기 전에 게임을 종료하세요.'
        'Checking GitHub for the latest Pukey Access release...' = 'GitHub에서 Pukey Access 최신 릴리스 확인 중…'
        'Checking the latest release...' = '최신 릴리스 확인 중…'
        'The GitHub release has an invalid version.' = 'GitHub 릴리스 버전이 잘못되었습니다.'
        'The mod is up to date.' = '모드는 최신 버전입니다.'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0}은 최신 버전입니다.'
        'The release does not contain a package with a verifiable SHA-256 digest.' = '릴리스에 검증 가능한 SHA-256 체크섬이 있는 패키지가 없습니다.'
        'The download URL or package size is invalid.' = '다운로드 주소 또는 패키지 크기가 잘못되었습니다.'
        'The update must be confirmed in the game. Check for updates again.' = '게임에서 업데이트를 확인해야 합니다. 다시 업데이트를 확인하세요.'
        'Verifying the package...' = '패키지 검증 중…'
        'The downloaded package does not match the published file.' = '다운로드한 패키지가 게시된 파일과 일치하지 않습니다.'
        'Missing file in the package: {0}' = '패키지에 파일이 없습니다: {0}'
        'The extracted package exceeds the size limit.' = '압축을 푼 패키지가 크기 제한을 초과했습니다.'
        'Extracting files...' = '파일 압축 해제 중…'
        'The package version does not match the release.' = '패키지 버전이 릴리스와 일치하지 않습니다.'
        'The game did not exit normally. Close it and run the installer.' = '게임이 정상 종료되지 않았습니다. 게임을 종료하고 설치 프로그램을 실행하세요.'
        'The NVDA bridge is still running.' = 'NVDA 브리지 프로그램이 아직 실행 중입니다.'
        'Installing mod files...' = '모드 파일 설치 중…'
        'Installation complete.' = '설치 완료.'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'Pukey Access {0}이 설치되었습니다. NVDA를 실행한 상태로 Steam에서 게임을 실행하세요.'
        'Pukey Access could not update.' = 'Pukey Access를 업데이트할 수 없습니다.'
    }
    'th' = @{
        'Downloading the mod package...' = 'กำลังดาวน์โหลดแพ็กเกจม็อด…'
        'The download exceeded the published size.' = 'ไฟล์ดาวน์โหลดมีขนาดเกินที่เผยแพร่ไว้'
        'Locating the game...' = 'กำลังค้นหาเกม…'
        'An update check is already in progress.' = 'กำลังตรวจสอบการอัปเดตอยู่แล้ว'
        'Could not find the game window.' = 'ไม่พบหน้าต่างเกม'
        'Close the game before installing or updating the mod.' = 'ปิดเกมก่อนติดตั้งหรืออัปเดตม็อด'
        'Checking GitHub for the latest Pukey Access release...' = 'กำลังตรวจสอบ Pukey Access เวอร์ชันล่าสุดบน GitHub…'
        'Checking the latest release...' = 'กำลังตรวจสอบเวอร์ชันล่าสุด…'
        'The GitHub release has an invalid version.' = 'รุ่นที่เผยแพร่บน GitHub ไม่ถูกต้อง'
        'The mod is up to date.' = 'ม็อดเป็นเวอร์ชันล่าสุดแล้ว'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0} เป็นเวอร์ชันล่าสุดแล้ว'
        'The release does not contain a package with a verifiable SHA-256 digest.' = 'รุ่นนี้ไม่มีแพ็กเกจที่มีค่า SHA-256 ที่ตรวจสอบได้'
        'The download URL or package size is invalid.' = 'URL ดาวน์โหลดหรือขนาดแพ็กเกจไม่ถูกต้อง'
        'The update must be confirmed in the game. Check for updates again.' = 'ต้องยืนยันการอัปเดตในเกม โปรดตรวจสอบการอัปเดตอีกครั้ง'
        'Verifying the package...' = 'กำลังตรวจสอบแพ็กเกจ…'
        'The downloaded package does not match the published file.' = 'แพ็กเกจที่ดาวน์โหลดไม่ตรงกับไฟล์ที่เผยแพร่'
        'Missing file in the package: {0}' = 'ไฟล์หายไปจากแพ็กเกจ: {0}'
        'The extracted package exceeds the size limit.' = 'แพ็กเกจที่แตกไฟล์แล้วมีขนาดเกินกำหนด'
        'Extracting files...' = 'กำลังแตกไฟล์…'
        'The package version does not match the release.' = 'เวอร์ชันแพ็กเกจไม่ตรงกับรุ่นที่เผยแพร่'
        'The game did not exit normally. Close it and run the installer.' = 'เกมไม่ได้ปิดตามปกติ โปรดปิดเกมแล้วเรียกใช้ตัวติดตั้ง'
        'The NVDA bridge is still running.' = 'บริดจ์ NVDA ยังทำงานอยู่'
        'Installing mod files...' = 'กำลังติดตั้งไฟล์ม็อด…'
        'Installation complete.' = 'ติดตั้งเสร็จแล้ว'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'ติดตั้ง Pukey Access {0} แล้ว เปิดเกมใน Steam ขณะเรียกใช้ NVDA'
        'Pukey Access could not update.' = 'ไม่สามารถอัปเดต Pukey Access ได้'
    }
    'zh-TW' = @{
        'Downloading the mod package...' = '正在下載模組包…'
        'The download exceeded the published size.' = '下載大小超過公布的大小。'
        'Locating the game...' = '正在查找游戲…'
        'An update check is already in progress.' = '正在檢查更新。'
        'Could not find the game window.' = '無法找到游戲窗口。'
        'Close the game before installing or updating the mod.' = '請在安裝或更新模組前關閉游戲。'
        'Checking GitHub for the latest Pukey Access release...' = '正在 GitHub 上檢查 Pukey Access 的最新版本…'
        'Checking the latest release...' = '正在檢查最新版本…'
        'The GitHub release has an invalid version.' = 'GitHub 發布版本無效。'
        'The mod is up to date.' = '模組已是最新版本。'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0} 已是最新版本。'
        'The release does not contain a package with a verifiable SHA-256 digest.' = '此版本不包含帶有可驗證 SHA-256 校驗值的包。'
        'The download URL or package size is invalid.' = '下載地址或包大小無效。'
        'The update must be confirmed in the game. Check for updates again.' = '請在游戲內確認更新。請重新檢查更新。'
        'Verifying the package...' = '正在驗證更新包…'
        'The downloaded package does not match the published file.' = '下載的包與發布檔案不一致。'
        'Missing file in the package: {0}' = '包內缺少檔案：{0}'
        'The extracted package exceeds the size limit.' = '解壓縮后的包超過大小限制。'
        'Extracting files...' = '正在解壓縮檔案…'
        'The package version does not match the release.' = '包版本與發布版本不一致。'
        'The game did not exit normally. Close it and run the installer.' = '游戲未正常退出。請關閉游戲并運行安裝程式。'
        'The NVDA bridge is still running.' = 'NVDA 橋接程式仍在運行。'
        'Installing mod files...' = '正在安裝模組檔案…'
        'Installation complete.' = '安裝完成。'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'Pukey Access {0} 已安裝。請保持 NVDA 運行并從 Steam 啟動游戲。'
        'Pukey Access could not update.' = '無法更新 Pukey Access。'
    }
    'es-419' = @{
        'Downloading the mod package...' = 'Descargando el paquete del mod...'
        'The download exceeded the published size.' = 'La descarga superó el tamaño publicado.'
        'Locating the game...' = 'Localizando el juego...'
        'An update check is already in progress.' = 'Ya se están buscando actualizaciones.'
        'Could not find the game window.' = 'No se encontró la ventana del juego.'
        'Close the game before installing or updating the mod.' = 'Cierra el juego antes de instalar o actualizar el mod.'
        'Checking GitHub for the latest Pukey Access release...' = 'Buscando la versión más reciente de Pukey Access en GitHub...'
        'Checking the latest release...' = 'Consultando la versión más reciente...'
        'The GitHub release has an invalid version.' = 'La versión publicada en GitHub no es válida.'
        'The mod is up to date.' = 'El mod está actualizado.'
        'Pukey Access {0} is up to date.' = 'Pukey Access {0} está actualizado.'
        'The release does not contain a package with a verifiable SHA-256 digest.' = 'La versión no contiene un paquete con SHA-256 verificable.'
        'The download URL or package size is invalid.' = 'La URL de descarga o el tamaño del paquete no es válido.'
        'The update must be confirmed in the game. Check for updates again.' = 'Debes confirmar la actualización en el juego. Vuelve a buscar actualizaciones.'
        'Verifying the package...' = 'Verificando el paquete...'
        'The downloaded package does not match the published file.' = 'El paquete descargado no coincide con el archivo publicado.'
        'Missing file in the package: {0}' = 'Falta un archivo en el paquete: {0}'
        'The extracted package exceeds the size limit.' = 'El paquete extraído supera el límite de tamaño.'
        'Extracting files...' = 'Extrayendo archivos...'
        'The package version does not match the release.' = 'La versión del paquete no coincide con la publicada.'
        'The game did not exit normally. Close it and run the installer.' = 'El juego no se cerró normalmente. Ciérralo y ejecuta el instalador.'
        'The NVDA bridge is still running.' = 'El puente de NVDA sigue ejecutándose.'
        'Installing mod files...' = 'Instalando archivos del mod...'
        'Installation complete.' = 'Instalación completada.'
        'Pukey Access {0} is installed. Open the game in Steam with NVDA running.' = 'Pukey Access {0} está instalado. Abre el juego en Steam con NVDA activo.'
        'Pukey Access could not update.' = 'No se pudo actualizar Pukey Access.'
    }
}

function Text([string]$Portuguese, [string]$EnglishText) {
    if ($Language -eq 'pt') { return $Portuguese }
    if ($extendedLocalized.ContainsKey($Language) -and $extendedLocalized[$Language].ContainsKey($EnglishText)) {
        return $extendedLocalized[$Language][$EnglishText]
    }
    if ($Language -eq 'es-419' -and $localized.ContainsKey($EnglishText)) { return $localized[$EnglishText][0] }
    if ($languageIndex.ContainsKey($Language) -and $localized.ContainsKey($EnglishText)) {
        return $localized[$EnglishText][$languageIndex[$Language]]
    }
    return $EnglishText
}

function Write-CheckResult([string]$State, [string]$Version = '', [string]$Notes = '') {
    $result = [IO.Path]::GetFullPath($CheckResultPath)
    $temporary = $result + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
    try {
        $content = "$State`t$Version"
        if ($State -eq 'available' -and $Notes) { $content += "`n$Notes" }
        [IO.File]::WriteAllText($temporary, $content, [Text.UTF8Encoding]::new($false))
        [IO.File]::Move($temporary, $result)
    } finally {
        if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
    }
}

function Report([string]$Message, [bool]$Failed = $false) {
    if ($InGame) {
        Add-Type -AssemblyName System.Windows.Forms
        $icon = if ($Failed) { 'Error' } else { 'Information' }
        [void][Windows.Forms.MessageBox]::Show($Message, 'Pukey Access', 'OK', $icon, 'Button1', 'DefaultDesktopOnly')
    } elseif ($ForInstaller) {
        [Console]::WriteLine($Message)
    } else {
        Write-Host $Message
    }
}

function Report-Progress([int]$Percent, [string]$Message) {
    if ($ForInstaller) {
        [Console]::WriteLine("PUKEY_PROGRESS`t$Percent`t$Message")
    }
}

function Receive-Package([string]$Url, [string]$Path, [long]$Size) {
    $message = Text 'Baixando o pacote do mod...' 'Downloading the mod package...'
    Report-Progress 10 $message
    $request = [Net.HttpWebRequest]::Create($Url)
    $request.Timeout = 90000
    $request.ReadWriteTimeout = 90000
    $response = $request.GetResponse()
    try {
        $source = $response.GetResponseStream()
        $target = [IO.File]::Create($Path)
        try {
            $buffer = New-Object byte[] 65536
            $received = 0L
            $previous = 10
            while (($count = $source.Read($buffer, 0, $buffer.Length)) -gt 0) {
                $received += $count
                if ($received -gt $Size) { throw (Text 'O download excedeu o tamanho publicado.' 'The download exceeded the published size.') }
                $target.Write($buffer, 0, $count)
                $percent = 10 + [int][Math]::Floor(65 * $received / $Size)
                if ($percent -gt $previous) {
                    Report-Progress $percent $message
                    $previous = $percent
                }
            }
        } finally {
            $target.Dispose()
            $source.Dispose()
        }
    } finally { $response.Dispose() }
}

function Restart-Game {
    Start-Process 'steam://rungameid/4150720'
}

function Get-ArchiveDigest([string]$Path) {
    $stream = [IO.File]::OpenRead($Path)
    try {
        $sha256 = [Security.Cryptography.SHA256]::Create()
        try {
            [BitConverter]::ToString($sha256.ComputeHash($stream)).Replace('-', '')
        } finally {
            $sha256.Dispose()
        }
    } finally {
        $stream.Dispose()
    }
}

try {
    Report-Progress 1 (Text 'Localizando o jogo...' 'Locating the game...')
    try { $ownsLock = $lock.WaitOne(0) } catch [Threading.AbandonedMutexException] { $ownsLock = $true }
    if (-not $ownsLock) { throw (Text 'Já há uma busca de atualizações em andamento.' 'An update check is already in progress.') }
    if ($InGame) {
        $GameRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../../../../..')).Path
    }
    $GameRoot = & $installer -GameRoot $GameRoot -LocateOnly -English:$English
    $bin = Join-Path $GameRoot 'PUKEY_GODDESS_SHOT_TRICK/Binaries/Win64'
    $installed = Join-Path $bin 'ue4ss/Mods/PukeyAccess'
    $gameExe = Join-Path $bin "$gameName.exe"
    $game = Get-Process -Name $gameName -ErrorAction SilentlyContinue |
        Where-Object Path -EQ $gameExe | Select-Object -First 1
    if ($InGame -and -not $game) { throw (Text 'Não encontrei a janela do jogo.' 'Could not find the game window.') }
    if (-not $InGame -and $game) { throw (Text 'Feche o jogo antes de instalar ou atualizar o mod.' 'Close the game before installing or updating the mod.') }

    if (-not $ForInstaller) { Write-Host (Text 'Buscando a versão mais recente de Pukey Access no GitHub...' 'Checking GitHub for the latest Pukey Access release...') }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $headers = @{ Accept = 'application/vnd.github+json' }
    Report-Progress 5 (Text 'Consultando a versão mais recente...' 'Checking the latest release...')
    $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$repository/releases/latest" -Headers $headers -TimeoutSec 25
    if ($release.tag_name -notmatch '^v([0-9]+\.[0-9]+\.[0-9]+)$') { throw (Text 'Versão inválida na release do GitHub.' 'The GitHub release has an invalid version.') }
    $version = [version]$Matches[1]
    $versionFile = Join-Path $installed 'Version.txt'
    $current = [version]'0.0.0'
    if (Test-Path -LiteralPath $versionFile) {
        $recorded = (Get-Content -LiteralPath $versionFile -Raw).Trim()
        if ($recorded -match '^[0-9]+\.[0-9]+\.[0-9]+$') { $current = [version]$recorded }
    }
    if ($current -ge $version) {
        if ($CheckResultPath) { Write-CheckResult 'current' "$current"; return }
        Report-Progress 100 (Text 'O mod está atualizado.' 'The mod is up to date.')
        $message = (Text 'Pukey Access {0} está atualizado.' 'Pukey Access {0} is up to date.') -f $current
        Report $message
        return
    }

    $asset = @($release.assets | Where-Object name -EQ $assetName)
    if ($asset.Count -ne 1 -or $asset[0].digest -notmatch '^sha256:([a-f0-9]{64})$') {
        throw (Text 'A release não contém um pacote com SHA-256 verificável.' 'The release does not contain a package with a verifiable SHA-256 digest.')
    }
    $digest = $Matches[1]
    $download = "https://github.com/$repository/releases/download/$($release.tag_name)/$assetName"
    if ($asset[0].browser_download_url -ine $download -or $asset[0].size -le 0 -or $asset[0].size -gt 64MB) {
        throw (Text 'O endereço ou o tamanho do pacote é inválido.' 'The download URL or package size is invalid.')
    }
    if ($CheckResultPath) { Write-CheckResult 'available' "$version" ([string]$release.body); return }
    if ($InGame -and $ApprovedVersion -ne "$version") {
        throw (Text 'A atualização precisa ser confirmada no jogo. Busque atualizações novamente.' 'The update must be confirmed in the game. Check for updates again.')
    }
    $tempRoot = (Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).Path
    $work = Join-Path $tempRoot ('PukeyAccess-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $work | Out-Null
    $archive = Join-Path $work $assetName
    Receive-Package $download $archive $asset[0].size
    Report-Progress 77 (Text 'Verificando o pacote...' 'Verifying the package...')
    if ((Get-Item -LiteralPath $archive).Length -ne $asset[0].size -or (Get-ArchiveDigest $archive) -ine $digest) {
        throw (Text 'O pacote baixado não corresponde ao arquivo publicado.' 'The downloaded package does not match the published file.')
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $package = Join-Path $work 'package'
    $required = @(
        'Version.txt', 'Install.ps1', 'Update.ps1',
        'dist/auto/PukeyAccessBridge.exe', 'dist/nvdaControllerClient.dll',
        'dist/NVDA-license.txt', 'dist/NVDA-readme.md', 'dist/loader/dwmapi.dll',
        'dist/loader/ue4ss/UE4SS.dll', 'dist/loader/ue4ss/LICENSE',
        'dist/loader/ue4ss/UE4SS-settings.ini', 'dist/loader/ue4ss/Mods/mods.txt',
        'mod/PukeyAccess/enabled.txt', 'mod/PukeyAccess/Scripts/main.lua',
        'mod/PukeyAccess/Scripts/gameplay.lua', 'mod/PukeyAccess/Scripts/settings.lua'
    )
    $zip = [IO.Compression.ZipFile]::OpenRead($archive)
    try {
        $expandedSize = 0
        $extracted = 0
        foreach ($name in $required) {
            $file = $zip.GetEntry($name)
            if (-not $file) { throw ((Text 'Arquivo ausente no pacote: {0}' 'Missing file in the package: {0}') -f $name) }
            $expandedSize += $file.Length
            if ($expandedSize -gt 96MB) { throw (Text 'Pacote descompactado excede o tamanho permitido.' 'The extracted package exceeds the size limit.') }
            $destination = Join-Path $package $name
            [void][IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($file, $destination)
            $extracted++
            Report-Progress (80 + [int][Math]::Floor(10 * $extracted / $required.Count)) (Text 'Extraindo arquivos...' 'Extracting files...')
        }
    } finally {
        $zip.Dispose()
    }
    if ((Get-Content -LiteralPath (Join-Path $package 'Version.txt') -Raw).Trim() -ne "$version") {
        throw (Text 'A versão do pacote difere da versão publicada.' 'The package version does not match the release.')
    }

    if ($InGame) {
        $game.Refresh()
        if (-not $game.HasExited) {
            if (-not $game.CloseMainWindow() -or -not $game.WaitForExit(30000)) {
                throw (Text 'O jogo não encerrou normalmente. Feche-o e execute o instalador.' 'The game did not exit normally. Close it and run the installer.')
            }
            $restart = $true
            $bridgePath = Join-Path $installed 'PukeyAccessBridge.exe'
            Get-Process -Name 'PukeyAccessBridge' -ErrorAction SilentlyContinue |
                Where-Object Path -EQ $bridgePath | ForEach-Object {
                    if (-not $_.WaitForExit(10000)) { throw (Text 'A ponte do NVDA ainda está em execução.' 'The NVDA bridge is still running.') }
                }
        }
    }

    Report-Progress 92 (Text 'Instalando arquivos do mod...' 'Installing mod files...')
    & $installer -GameRoot $GameRoot -PackageRoot $package -English:$English | Out-Null
    Report-Progress 100 (Text 'Instalação concluída.' 'Installation complete.')
    if ($restart) {
        Restart-Game
        $restart = $false
    } else {
        Report ((Text 'Pukey Access {0} instalado. Abra o jogo pela Steam com o NVDA ativo.' 'Pukey Access {0} is installed. Open the game in Steam with NVDA running.') -f $version)
    }
} catch {
    $exitCode = 1
    if ($CheckResultPath) {
        Write-CheckResult 'error'
    } else {
        $message = Text 'Não foi possível atualizar o Pukey Access.' 'Pukey Access could not update.'
        Report "$message`n$($_.Exception.Message)" $true
    }
    if ($restart) { Restart-Game }
} finally {
    try {
        if ($work -and (Test-Path -LiteralPath $work)) { [IO.Directory]::Delete($work, $true) }
    } finally {
        if ($ownsLock) { $lock.ReleaseMutex() }
        $lock.Dispose()
    }
}
exit $exitCode
