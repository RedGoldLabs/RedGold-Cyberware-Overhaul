# Builds the Vortex-installable zip from src\ (plus a README copy inside the CET mod folder).
# Output: dist\RedGold_Cyberware_Overhaul_v<version>.zip, also copied to Downloads\RedGold_Release\.
# Install ONLY that zip in Vortex - never this project folder.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$root = $PSScriptRoot
$version = '1.2.2'
$name = "RedGold_Cyberware_Overhaul_v$version.zip"
$zip = Join-Path $root "dist\$name"
$readmeTarget = 'bin/x64/plugins/cyber_engine_tweaks/mods/RedGoldCyberwareOverhaul/README.md'

New-Item -ItemType Directory -Force (Join-Path $root 'dist') | Out-Null
if (Test-Path $zip) { Remove-Item $zip -Force }

$src = (Resolve-Path (Join-Path $root 'src')).Path
$archive = [IO.Compression.ZipFile]::Open($zip, 'Create')
try {
  Get-ChildItem $src -Recurse -File | Where-Object { $_.Name -ne 'settings.txt' } | ForEach-Object {
    $entry = $_.FullName.Substring($src.Length + 1).Replace('\', '/')
    [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $_.FullName, $entry) | Out-Null
  }
  [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $root 'README.md'), $readmeTarget) | Out-Null
} finally { $archive.Dispose() }

$release = Join-Path ([Environment]::GetFolderPath('UserProfile')) 'Downloads\RedGold_Release'
New-Item -ItemType Directory -Force $release | Out-Null
Copy-Item $zip (Join-Path $release $name) -Force
Write-Output "Built $zip"
Write-Output "Copied to $(Join-Path $release $name)"
