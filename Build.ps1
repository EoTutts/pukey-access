$ErrorActionPreference = 'Stop'
$cache = Join-Path $PSScriptRoot '.local'
$dist = Join-Path $PSScriptRoot 'dist'
New-Item -ItemType Directory -Path $cache, $dist -Force | Out-Null

function Get-VerifiedArchive([string]$Name, [string]$Uri, [string]$Sha256) {
    $path = Join-Path $cache $Name
    if (-not (Test-Path -LiteralPath $path)) {
        Invoke-WebRequest -Uri $Uri -OutFile $path
    }
    if ((Get-FileHash -LiteralPath $path).Hash -ne $Sha256) {
        throw "SHA-256 inesperado para $path"
    }
    return $path
}

function Export-ArchiveEntry($Zip, [string]$Name, [string]$Destination) {
    $entry = $Zip.GetEntry($Name)
    if (-not $entry) { throw "Arquivo ausente no pacote: $Name" }
    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $Destination, $true)
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$nvdaArchive = Get-VerifiedArchive 'nvda.zip' `
    'https://download.nvaccess.org/releases/2026.3/nvda_2026.3_controllerClient.zip' `
    'E38A00689EAB422F13AAED9AAAACDD3AE96411643B6F2F5FBF86222660AC7938'
$nvda = [IO.Compression.ZipFile]::OpenRead($nvdaArchive)
try {
    $controllerDll = Join-Path $dist 'nvdaControllerClient.dll'
    Export-ArchiveEntry $nvda 'x64/nvdaControllerClient.dll' $controllerDll
    Export-ArchiveEntry $nvda 'license.txt' (Join-Path $dist 'NVDA-license.txt')
    Export-ArchiveEntry $nvda 'readme.md' (Join-Path $dist 'NVDA-readme.md')
} finally {
    $nvda.Dispose()
}
$signature = Get-AuthenticodeSignature -LiteralPath $controllerDll
if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'CN=NV Access Limited(?:,|$)') {
    throw 'Assinatura inesperada do NVDA Controller Client.'
}

$loaderPrefix = ''
try {
    $loaderArchive = Get-VerifiedArchive 'ue4ss.zip' `
        'https://github.com/UE4SS-RE/RE-UE4SS/releases/download/experimental-latest/UE4SS_v4.0.0-49-gb35c8f21.zip' `
        '23e5a2e22a5129a28d13139d9434041e540ffc625f629fda048fd022e96ccf18'
} catch {
    if (-not $_.Exception.Response -or [int]$_.Exception.Response.StatusCode -ne 404) { throw }
    # The experimental release rotates its assets. Reuse the loader shipped in our verified stable release.
    $loaderArchive = Get-VerifiedArchive 'verified-v1.2.1.zip' `
        'https://github.com/EoTutts/pukey-access/releases/download/v1.2.1/PukeyAccess-Windows-x64.zip' `
        'D8D7F55061427F8DBE51DE4F9D93257679AAC84CCEF5163B22F215B9E20C6B81'
    $loaderPrefix = 'dist/loader/'
}
$loader = [IO.Compression.ZipFile]::OpenRead($loaderArchive)
try {
    $ue4ss = Join-Path $dist 'loader/ue4ss'
    New-Item -ItemType Directory -Path (Join-Path $ue4ss 'Mods') -Force | Out-Null
    Export-ArchiveEntry $loader "${loaderPrefix}dwmapi.dll" (Join-Path $dist 'loader/dwmapi.dll')
    foreach ($name in 'UE4SS.dll', 'UE4SS-settings.ini', 'LICENSE') {
        Export-ArchiveEntry $loader "${loaderPrefix}ue4ss/$name" (Join-Path $ue4ss $name)
    }
    $settings = Join-Path $ue4ss 'UE4SS-settings.ini'
    ((Get-Content -LiteralPath $settings -Raw) -replace '(?m)^(HookProcessInternal|HookProcessLocalScriptFunction) = 1', '$1 = 0') |
        Set-Content -LiteralPath $settings -Encoding Ascii -NoNewline
    Set-Content -LiteralPath (Join-Path $ue4ss 'Mods/mods.txt') -Value 'PukeyAccess : 1' -Encoding Ascii
} finally {
    $loader.Dispose()
}

$compiler = Join-Path $env:windir 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
if (-not (Test-Path -LiteralPath $compiler)) { throw 'Compilador C# do .NET Framework x64 ausente.' }
$output = Join-Path $dist 'PukeyAccessBridge.exe'
$sources = 'bridge/Program.cs', 'bridge/AudioCues.cs' | ForEach-Object { Join-Path $PSScriptRoot $_ }
$audio = 'Target.pcm', 'Proximity.pcm' | ForEach-Object {
    '/resource:{0},{1}' -f (Join-Path $PSScriptRoot "bridge/Audio/$_"), $_
}
& $compiler /nologo /target:exe /platform:x64 /optimize+ "/out:$output" $audio $sources
if ($LASTEXITCODE -ne 0) { throw "Falha ao compilar a ponte NVDA ($LASTEXITCODE)." }
$autoDir = Join-Path $dist 'auto'
New-Item -ItemType Directory -Path $autoDir -Force | Out-Null
$autoBridge = Join-Path $autoDir 'PukeyAccessBridge.exe'
& $compiler /nologo /target:winexe /platform:x64 /optimize+ /define:WINDOWLESS "/out:$autoBridge" $audio $sources
if ($LASTEXITCODE -ne 0) { throw "Falha ao compilar a ponte de início automático ($LASTEXITCODE)." }
Write-Output "Ponte NVDA e carregador preparados em $dist"
