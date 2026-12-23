param([string]$OutputDirectory = (Join-Path $PSScriptRoot '.local/release'))

$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'Build.ps1')
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$OutputDirectory = (Resolve-Path -LiteralPath $OutputDirectory).Path
$root = $PSScriptRoot
$installFiles = 'Install.ps1', 'Update.ps1', 'Instalar ou atualizar pelo GitHub.cmd', 'release/README.md'
$modFiles = $installFiles + @(
    'Version.txt', 'Instalar Pukey Access.cmd',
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
                $entryName = if ($file -eq 'release/README.md') { 'README.md' } else { $file }
                if ($file -match '\.(ps1|cmd)$') {
                    $entry = $zip.CreateEntry($entryName)
                    $encoding = if ($file -like '*.ps1') { [Text.UTF8Encoding]::new($true) } else { [Text.Encoding]::ASCII }
                    $writer = [IO.StreamWriter]::new($entry.Open(), $encoding)
                    try {
                        $writer.Write(([IO.File]::ReadAllText($source) -replace '\r?\n', [Environment]::NewLine))
                    } finally {
                        $writer.Dispose()
                    }
                } else {
                    [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $source, $entryName)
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

Write-Package 'PukeyAccess-Instalador.zip' $installFiles
Write-Package 'PukeyAccess-Windows-x64.zip' $modFiles
