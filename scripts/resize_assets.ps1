<#
Script: resize_assets.ps1
Propósito: Redimensionar y centrar las imágenes de icon y splash para que se muestren completas.
Uso:
  .\scripts\resize_assets.ps1 [-IconScalePct 60] [-SplashMaxWidthPct 80] [-SplashCanvasWidth 1242] [-SplashCanvasHeight 2436]

Notas: Requiere Windows PowerShell con acceso a System.Drawing (Windows). Crea backups automáticos.
#>
param(
    [int]
    $IconScalePct = 60,

    [int]
    $SplashMaxWidthPct = 80,

    [int]
    $SplashCanvasWidth = 1242,

    [int]
    $SplashCanvasHeight = 2436
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $MyInvocation.MyCommand.Path | Split-Path -Parent
$assetsDir = Join-Path $repoRoot "assets\images"
if (-not (Test-Path $assetsDir)) { Write-Error "assets/images not found"; exit 1 }

$iconPath = Join-Path $assetsDir 'icon.png'
$splashPath = Join-Path $assetsDir 'splash.png'

if (-not (Test-Path $iconPath)) { Write-Error "icon.png not found at $iconPath"; exit 1 }
if (-not (Test-Path $splashPath)) { Write-Error "splash.png not found at $splashPath"; exit 1 }

$timestamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
$backupDir = Join-Path $assetsDir "backup-$timestamp"
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

Copy-Item $iconPath $backupDir
Copy-Item $splashPath $backupDir
Write-Host "Backed up originals to $backupDir"

Add-Type -AssemblyName System.Drawing

function Resize-And-Center {
    param(
        [string] $sourcePath,
        [string] $destPath,
        [int] $canvasW,
        [int] $canvasH,
        [int] $maxInnerW,
        [int] $maxInnerH
    )

    $src = [System.Drawing.Image]::FromFile($sourcePath)
    # Calculate scale to fit within maxInnerW x maxInnerH
    $scaleW = $maxInnerW / $src.Width
    $scaleH = $maxInnerH / $src.Height
    $scale = [math]::Min($scaleW, $scaleH)
    if ($scale -gt 1) { $scale = 1 }

    $newW = [int]([math]::Round($src.Width * $scale))
    $newH = [int]([math]::Round($src.Height * $scale))

    $canvas = New-Object System.Drawing.Bitmap($canvasW, $canvasH)
    $g = [System.Drawing.Graphics]::FromImage($canvas)
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality

    $destX = [int](($canvasW - $newW) / 2)
    $destY = [int](($canvasH - $newH) / 2)

    $rect = New-Object System.Drawing.Rectangle($destX, $destY, $newW, $newH)
    $g.DrawImage($src, $rect)

    $encoder = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/png' }
    $encoderParams = New-Object System.Drawing.Imaging.EncoderParameters(1)
    $encoderParams.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, 90)

    $canvas.Save($destPath, $encoder, $encoderParams)

    $g.Dispose()
    $canvas.Dispose()
    $src.Dispose()
}

# ICON: canvas 1024x1024, inner max size = IconScalePct% of canvas
$iconCanvas = 1024
$iconInnerMax = [int]([math]::Round($iconCanvas * ($IconScalePct / 100)))
$tempIcon = Join-Path $assetsDir 'icon_resized.png'
Resize-And-Center -sourcePath $iconPath -destPath $tempIcon -canvasW $iconCanvas -canvasH $iconCanvas -maxInnerW $iconInnerMax -maxInnerH $iconInnerMax
Move-Item -Force $tempIcon $iconPath
Write-Host "Icon resized and centered to $iconCanvas x $iconCanvas with inner max ${IconScalePct}%"

# SPLASH: canvas SplashCanvasWidth x SplashCanvasHeight, inner max width = SplashMaxWidthPct% of canvas width
$splashCanvasW = $SplashCanvasWidth
$splashCanvasH = $SplashCanvasHeight
$splashInnerMaxW = [int]([math]::Round($splashCanvasW * ($SplashMaxWidthPct / 100)))
$splashInnerMaxH = [int]([math]::Round($splashCanvasH * 0.8))
$tempSplash = Join-Path $assetsDir 'splash_resized.png'
Resize-And-Center -sourcePath $splashPath -destPath $tempSplash -canvasW $splashCanvasW -canvasH $splashCanvasH -maxInnerW $splashInnerMaxW -maxInnerH $splashInnerMaxH
Move-Item -Force $tempSplash $splashPath
Write-Host "Splash resized and centered to ${splashCanvasW} x ${splashCanvasH} with inner max width ${SplashMaxWidthPct}%"

Write-Host "Done resizing. Run flutter build/run or let me regenerate icons/splash now."
