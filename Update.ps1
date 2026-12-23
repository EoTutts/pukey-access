param(
    [string]$GameRoot,
    [switch]$InGame,
    [switch]$English,
    [switch]$ForInstaller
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

function Text([string]$Portuguese, [string]$EnglishText) {
    if ($English) { $EnglishText } else { $Portuguese }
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
        $message = if ($English) { "Pukey Access $current is up to date." } else { "Pukey Access $current está atualizado." }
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
    $tempRoot = (Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).Path
    $work = Join-Path $tempRoot ('PukeyAccess-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $work | Out-Null
    $archive = Join-Path $work $assetName
    Invoke-WebRequest -Uri $download -UseBasicParsing -OutFile $archive -TimeoutSec 90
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
        foreach ($name in $required) {
            $file = $zip.GetEntry($name)
            if (-not $file) { throw (Text "Arquivo ausente no pacote: $name" "Missing file in the package: $name") }
            $expandedSize += $file.Length
            if ($expandedSize -gt 96MB) { throw (Text 'Pacote descompactado excede o tamanho permitido.' 'The extracted package exceeds the size limit.') }
            $destination = Join-Path $package $name
            [void][IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($file, $destination)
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

    & $installer -GameRoot $GameRoot -PackageRoot $package -English:$English | Out-Null
    if ($restart) {
        Restart-Game
        $restart = $false
    } else {
        Report (Text "Pukey Access $version instalado. Abra o jogo pela Steam com o NVDA ativo." "Pukey Access $version is installed. Open the game in Steam with NVDA running.")
    }
} catch {
    $exitCode = 1
    $message = if ($English) { 'Pukey Access could not update.' } else { 'Não foi possível atualizar o Pukey Access.' }
    Report "$message`n$($_.Exception.Message)" $true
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
