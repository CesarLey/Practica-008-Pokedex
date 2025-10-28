param(
    [Parameter(Mandatory=$true)]
    [string]$IconPath,

    [Parameter(Mandatory=$true)]
    [string]$SplashPath
)

# Script para reemplazar icon.jpg y splash.jpg dentro de assets/images
# y regenerar iconos y splash usando flutter_launcher_icons y flutter_native_splash.
# Uso:
#   .\scripts\update_assets.ps1 -IconPath "C:\ruta\a\nuevo_icon.png" -SplashPath "C:\ruta\a\nuevo_splash.png"

$repoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path | Split-Path -Parent
$assetsDir = Join-Path $repoRoot "assets\images"

if (-not (Test-Path $IconPath)) {
    Write-Error "Icon file not found: $IconPath"
    exit 1
}
if (-not (Test-Path $SplashPath)) {
    Write-Error "Splash file not found: $SplashPath"
    exit 1
}

if (-not (Test-Path $assetsDir)) {
    Write-Host "Creating assets/images directory: $assetsDir"
    New-Item -ItemType Directory -Path $assetsDir -Force | Out-Null
}

# Backup existing files
$timestamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
$backupDir = Join-Path $repoRoot "assets\images\backup-$timestamp"
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

if (Test-Path (Join-Path $assetsDir 'icon.jpg')) {
    Copy-Item (Join-Path $assetsDir 'icon.jpg') $backupDir
}
if (Test-Path (Join-Path $assetsDir 'splash.jpg')) {
    Copy-Item (Join-Path $assetsDir 'splash.jpg') $backupDir
}

# Copy new files (convert to jpg if necessary by just renaming extension — ensure formats supported)
Copy-Item $IconPath (Join-Path $assetsDir 'icon.jpg') -Force
Copy-Item $SplashPath (Join-Path $assetsDir 'splash.jpg') -Force

Write-Host "Replaced assets/images/icon.jpg and assets/images/splash.jpg. Backed up originals to $backupDir"

# Run flutter pub get then regenerate icons and splash
Write-Host "Running flutter pub get..."
flutter pub get

Write-Host "Generating app icons with flutter_launcher_icons..."
flutter pub run flutter_launcher_icons:main

Write-Host "Generating native splash with flutter_native_splash..."
flutter pub run flutter_native_splash:create

Write-Host "Done. Build and run your app to verify the new icon and splash."
