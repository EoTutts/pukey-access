param(
    [string]$GameRoot,
    [switch]$InGame,
    [switch]$English,
    [switch]$ForInstaller,
    [ValidateSet('pt', 'en', 'es', 'fr', 'tr')][string]$Language,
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

function Text([string]$Portuguese, [string]$EnglishText) {
    if ($Language -eq 'pt') { return $Portuguese }
    if ($languageIndex.ContainsKey($Language) -and $localized.ContainsKey($EnglishText)) {
        return $localized[$EnglishText][$languageIndex[$Language]]
    }
    return $EnglishText
}

function Write-CheckResult([string]$State, [string]$Version = '') {
    $result = [IO.Path]::GetFullPath($CheckResultPath)
    $temporary = $result + '.' + [Guid]::NewGuid().ToString('N') + '.tmp'
    try {
        [IO.File]::WriteAllText($temporary, "$State`t$Version", [Text.UTF8Encoding]::new($false))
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
    if ($CheckResultPath) { Write-CheckResult 'available' "$version"; return }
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
