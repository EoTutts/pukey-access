param([string]$OutputDirectory = (Join-Path $PSScriptRoot '.local/release'))

$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'Build.ps1')
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path
$root = $PSScriptRoot
$modFiles = @(
    'Install.ps1', 'Update.ps1', 'README.md', 'README.pt-BR.md', 'Version.txt',
    'dist/auto/PukeyAccessBridge.exe', 'dist/nvdaControllerClient.dll',
    'dist/NVDA-license.txt', 'dist/NVDA-readme.md', 'dist/loader/dwmapi.dll',
    'dist/loader/ue4ss/UE4SS.dll', 'dist/loader/ue4ss/LICENSE',
    'dist/loader/ue4ss/UE4SS-settings.ini', 'dist/loader/ue4ss/Mods/mods.txt',
    'mod/PukeyAccess/enabled.txt', 'mod/PukeyAccess/Scripts/main.lua',
    'mod/PukeyAccess/Scripts/gameplay.lua', 'mod/PukeyAccess/Scripts/settings.lua'
)

Add-Type -AssemblyName System.IO.Compression.FileSystem
function Write-Package([string]$Name, [string[]]$Files) {
    $path = Join-Path $OutputDirectory $Name
    $temporary = Join-Path $OutputDirectory ([Guid]::NewGuid().ToString('N') + '.zip')
    try {
        $zip = [IO.Compression.ZipFile]::Open($temporary, [IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($file in $Files) {
                $source = Join-Path $root $file
                if ($file -like '*.ps1') {
                    $entry = $zip.CreateEntry($file)
                    $writer = [IO.StreamWriter]::new($entry.Open(), [Text.UTF8Encoding]::new($true))
                    try {
                        $writer.Write(([IO.File]::ReadAllText($source) -replace '\r?\n', [Environment]::NewLine))
                    } finally {
                        $writer.Dispose()
                    }
                } else {
                    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $source, $file)
                }
            }
        } finally {
            $zip.Dispose()
        }
        Move-Item -LiteralPath $temporary -Destination $path -Force
        Write-Output $path
    } finally {
        if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force }
    }
}

$compiler = Join-Path $env:windir 'Microsoft.NET/Framework64/v4.0.30319/csc.exe'
$installerExe = Join-Path $OutputDirectory 'PukeyAccess-Installer.exe'
$installerSource = Join-Path $PSScriptRoot 'installer/Installer.cs'
$resources = 'Install.ps1', 'Update.ps1' | ForEach-Object {
    '/resource:{0},{1}' -f (Join-Path $PSScriptRoot $_), $_
}
& $compiler /nologo /codepage:65001 /target:winexe /platform:x64 /optimize+ /r:System.Windows.Forms.dll /r:System.Drawing.dll "/out:$installerExe" $resources $installerSource
if ($LASTEXITCODE -ne 0) { throw "Installer build failed ($LASTEXITCODE)." }
Write-Output $installerExe
Write-Package 'PukeyAccess-Windows-x64.zip' $modFiles
