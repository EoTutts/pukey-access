param(
    [string]$GameRoot,
    [string]$PackageRoot = $PSScriptRoot,
    [switch]$LocateOnly,
    [switch]$English
)

$ErrorActionPreference = 'Stop'
function Text([string]$Portuguese, [string]$EnglishText) {
    if ($English) { $EnglishText } else { $Portuguese }
}

$steam = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -Name SteamPath -ErrorAction SilentlyContinue).SteamPath
if (-not $GameRoot -and $steam) {
    $libraries = @($steam)
    $config = Join-Path $steam 'steamapps/libraryfolders.vdf'
    if (Test-Path -LiteralPath $config) {
        $libraries += Select-String -LiteralPath $config -Pattern '"path"\s+"([^"]+)"' |
            ForEach-Object { $_.Matches[0].Groups[1].Value.Replace('\\', '\') }
    }
    foreach ($library in $libraries) {
        $manifest = Join-Path $library 'steamapps/appmanifest_4150720.acf'
        if (Test-Path -LiteralPath $manifest) {
            $installed = Select-String -LiteralPath $manifest -Pattern '"installdir"\s+"([^"]+)"'
            if ($installed) {
                $GameRoot = Join-Path $library ('steamapps/common/' + $installed.Matches[0].Groups[1].Value)
                break
            }
        }
    }
}
if (-not $GameRoot) { throw (Text 'A Steam não encontrou o jogo. Instale PUKEY GODDESS SHOT TRICK pela Steam e tente novamente.' 'Steam could not find the game. Install PUKEY GODDESS SHOT TRICK through Steam and try again.') }
$bin = Join-Path $GameRoot 'PUKEY_GODDESS_SHOT_TRICK/Binaries/Win64'
$game = Join-Path $bin 'PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping.exe'
if (-not (Test-Path -LiteralPath $game)) { throw (Text "Executável do jogo ausente em $bin." "The game executable was not found in $bin.") }
$GameRoot = (Resolve-Path -LiteralPath $GameRoot).Path
if ($LocateOnly) { return $GameRoot }
$bin = Join-Path $GameRoot 'PUKEY_GODDESS_SHOT_TRICK/Binaries/Win64'
if (Get-Process -Name 'PUKEY_GODDESS_SHOT_TRICK-Win64-Shipping' -ErrorAction SilentlyContinue) {
    throw (Text 'Feche o jogo antes de instalar ou atualizar o mod.' 'Close the game before installing or updating the mod.')
}

$dist = Join-Path $PackageRoot 'dist'
$bridge = Join-Path $dist 'auto/PukeyAccessBridge.exe'
$nvdaFiles = foreach ($name in 'nvdaControllerClient.dll', 'NVDA-license.txt', 'NVDA-readme.md') {
    Join-Path $dist $name
}
$modSource = Join-Path $PackageRoot 'mod/PukeyAccess'
$scripts = foreach ($name in 'main.lua', 'gameplay.lua', 'settings.lua') {
    Join-Path $modSource "Scripts/$name"
}
$enabled = Join-Path $modSource 'enabled.txt'
$updateFiles = 'Install.ps1', 'Update.ps1', 'Version.txt' | ForEach-Object {
    Join-Path $PackageRoot $_
}
$loaderSource = Join-Path $dist 'loader/ue4ss'
$proxySource = Join-Path $dist 'loader/dwmapi.dll'
$loaderFiles = @(
    $proxySource
    Join-Path $loaderSource 'UE4SS.dll'
    Join-Path $loaderSource 'UE4SS-settings.ini'
    Join-Path $loaderSource 'LICENSE'
    Join-Path $loaderSource 'Mods/mods.txt'
)
foreach ($file in @($bridge, $enabled) + $nvdaFiles + $scripts + $loaderFiles + $updateFiles) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw (Text "Pacote incompleto. Arquivo ausente: $file" "The package is incomplete. Missing file: $file") }
}
$loader = Join-Path $bin 'ue4ss'
$proxy = Join-Path $bin 'dwmapi.dll'
$hasProxy = Test-Path -LiteralPath $proxy
$hasLoader = Test-Path -LiteralPath (Join-Path $loader 'UE4SS.dll')
if ($hasProxy -and -not $hasLoader) { throw (Text "Existe um dwmapi.dll de outra instalação em $bin." "A dwmapi.dll from another installation exists in $bin.") }
if (-not $hasLoader) {
    if (Test-Path -LiteralPath $loader) { throw (Text "A pasta $loader já existe, mas está incompleta." "The existing $loader folder is incomplete.") }
    Copy-Item -LiteralPath $loaderSource -Destination $loader -Recurse
    Copy-Item -LiteralPath $proxySource -Destination $proxy
} elseif (-not $hasProxy) {
    throw (Text "O UE4SS em $loader precisa de um carregador ativo para este jogo." "The UE4SS installation in $loader needs an active loader for this game.")
}

$modDir = Join-Path $loader 'Mods/PukeyAccess'
$transaction = Join-Path $loader ('.PukeyAccess-' + [Guid]::NewGuid().ToString('N'))
$staged = Join-Path $transaction 'new'
$backup = Join-Path $transaction 'previous'
$committed = $false
try {
    New-Item -ItemType Directory -Path (Join-Path $staged 'Scripts'), (Split-Path -Parent $modDir) -Force | Out-Null
    Copy-Item -LiteralPath (@($bridge, $enabled) + $nvdaFiles + $updateFiles) -Destination $staged
    Copy-Item -LiteralPath $scripts -Destination (Join-Path $staged 'Scripts')
    if (Test-Path -LiteralPath $modDir) { [IO.Directory]::Move($modDir, $backup) }
    [IO.Directory]::Move($staged, $modDir)
    $committed = $true
} finally {
    if (-not $committed -and (Test-Path -LiteralPath $backup)) {
        [IO.Directory]::Move($backup, $modDir)
    }
    if (Test-Path -LiteralPath $transaction) {
        [IO.Directory]::Delete($transaction, $true)
    }
}
Write-Output (Text "Pukey Access instalado em $modDir" "Pukey Access installed in $modDir")
