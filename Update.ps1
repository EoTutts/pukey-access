param(
    [string]$GameRoot,
    [switch]$InGame,
    [switch]$English
)

$ErrorActionPreference = 'Stop'
$repository = 'EoTutts/pukey-access'
$assetName = 'PukeyAccess-Windows-x64.zip'
$gameName = 'PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping'
$installer = Join-Path $PSScriptRoot 'Install.ps1'
$work = $null
$restart = $false
$exitCode = 0
$lock = [Threading.Mutex]::new($false, 'Local\PukeyAccess-Updater')
$ownsLock = $false

function Report([string]$Message, [bool]$Failed = $false) {
    if ($InGame) {
        Add-Type -AssemblyName System.Windows.Forms
        $icon = if ($Failed) { 'Error' } else { 'Information' }
        [void][Windows.Forms.MessageBox]::Show($Message, 'Pukey Access', 'OK', $icon, 'Button1', 'DefaultDesktopOnly')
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
    if (-not $ownsLock) { throw 'Já há uma busca de atualizações em andamento.' }
    if ($InGame) {
        $GameRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../../../../../..')).Path
    }
    $GameRoot = & $installer -GameRoot $GameRoot -LocateOnly
    $bin = Join-Path $GameRoot 'PUKEY_GODDESS_SHOT_TRICK/Binaries/Win64'
    $installed = Join-Path $bin 'ue4ss/Mods/PukeyAccess'
    $gameExe = Join-Path $bin "$gameName.exe"
    $game = Get-Process -Name $gameName -ErrorAction SilentlyContinue |
        Where-Object Path -EQ $gameExe | Select-Object -First 1
    if ($InGame -and -not $game) { throw 'Não encontrei a janela do jogo.' }
    if (-not $InGame -and $game) { throw 'Feche o jogo antes de instalar ou atualizar o mod.' }

    Write-Host 'Buscando a versão mais recente de Pukey Access no GitHub...'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $headers = @{ Accept = 'application/vnd.github+json' }
    $release = Invoke-RestMethod -Uri "https://api.github.com/repos/$repository/releases/latest" -Headers $headers -TimeoutSec 25
    if ($release.tag_name -notmatch '^v([0-9]+\.[0-9]+\.[0-9]+)$') { throw 'Versão inválida na release do GitHub.' }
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
        throw 'A release não contém um pacote com SHA-256 verificável.'
    }
    $digest = $Matches[1]
    $download = "https://github.com/$repository/releases/download/$($release.tag_name)/$assetName"
    if ($asset[0].browser_download_url -ine $download -or $asset[0].size -le 0 -or $asset[0].size -gt 64MB) {
        throw 'O endereço ou o tamanho do pacote é inválido.'
    }
    $tempRoot = (Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).Path
    $work = Join-Path $tempRoot ('PukeyAccess-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $work | Out-Null
    $archive = Join-Path $work $assetName
    Invoke-WebRequest -Uri $download -UseBasicParsing -OutFile $archive -TimeoutSec 90
    if ((Get-Item -LiteralPath $archive).Length -ne $asset[0].size -or (Get-ArchiveDigest $archive) -ine $digest) {
        throw 'O pacote baixado não corresponde ao arquivo publicado.'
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
            if (-not $file) { throw "Arquivo ausente no pacote: $name" }
            $expandedSize += $file.Length
            if ($expandedSize -gt 96MB) { throw 'Pacote descompactado excede o tamanho permitido.' }
            $destination = Join-Path $package $name
            [void][IO.Directory]::CreateDirectory((Split-Path -Parent $destination))
            [IO.Compression.ZipFileExtensions]::ExtractToFile($file, $destination)
        }
    } finally {
        $zip.Dispose()
    }
    if ((Get-Content -LiteralPath (Join-Path $package 'Version.txt') -Raw).Trim() -ne "$version") {
        throw 'A versão do pacote difere da versão publicada.'
    }

    if ($InGame) {
        $game.Refresh()
        if (-not $game.HasExited) {
            if (-not $game.CloseMainWindow() -or -not $game.WaitForExit(30000)) {
                throw 'O jogo não encerrou normalmente. Feche-o e execute o instalador.'
            }
            $restart = $true
            $bridgePath = Join-Path $installed 'PukeyAccessBridge.exe'
            Get-Process -Name 'PukeyAccessBridge' -ErrorAction SilentlyContinue |
                Where-Object Path -EQ $bridgePath | ForEach-Object {
                    if (-not $_.WaitForExit(10000)) { throw 'A ponte do NVDA ainda está em execução.' }
                }
        }
    }

    & $installer -GameRoot $GameRoot -PackageRoot $package
    if ($restart) {
        Restart-Game
        $restart = $false
    } else {
        Report "Pukey Access $version instalado. Abra o jogo pela Steam."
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
