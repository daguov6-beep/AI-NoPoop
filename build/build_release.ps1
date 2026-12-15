<#
.SYNOPSIS
    Generates assets/app.ico (256x256 + 64x64 + 32x32 PNG-compressed Windows ICO)
    and compiles AI-NoPoop-Windows.exe + AI-NoPoop-macOS.zip into dist/.
#>
$ErrorActionPreference = "Stop"
$Root   = Split-Path -Parent $PSScriptRoot
$Dist   = Join-Path $Root "dist"
$Assets = Join-Path $Root "assets"
$SrcCs  = Join-Path $Root "src\win\AI-NoPoop.cs"
$IcoOut = Join-Path $Assets "app.ico"
$ExeOut = Join-Path $Dist "AI-NoPoop-Windows.exe"

New-Item -ItemType Directory -Path $Dist -Force | Out-Null
New-Item -ItemType Directory -Path $Assets -Force | Out-Null

# 1. Generate multi-size crisp PNG-in-ICO icon (256, 64, 32) using native System.Drawing
Add-Type -AssemblyName System.Drawing

function New-NoPoopBitmap([int]$Size) {
    $bmp = New-Object System.Drawing.Bitmap($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.Clear([System.Drawing.Color]::Transparent)

    $s = $Size / 256.0
    $g.ScaleTransform($s, $s)

    # Rounded dark navy badge
    $gp = New-Object System.Drawing.Drawing2D.GraphicsPath
    $r = 52; $x = 12; $y = 12; $w = 232; $h = 232
    $gp.AddArc($x, $y, $r*2, $r*2, 180, 90)
    $gp.AddArc($x+$w-$r*2, $y, $r*2, $r*2, 270, 90)
    $gp.AddArc($x+$w-$r*2, $y+$h-$r*2, $r*2, $r*2, 0, 90)
    $gp.AddArc($x, $y+$h-$r*2, $r*2, $r*2, 90, 90)
    $gp.CloseFigure()
    $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.PointF(12,12)),
        (New-Object System.Drawing.PointF(244,244)),
        [System.Drawing.Color]::FromArgb(255,30,41,59),
        [System.Drawing.Color]::FromArgb(255,15,23,42)
    )
    $g.FillPath($bgBrush, $gp)
    $borderPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255,51,65,85), 5)
    $g.DrawPath($borderPen, $gp)

    # Stacked cartoon poop tiers
    $poopBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush(
        (New-Object System.Drawing.PointF(128,60)),
        (New-Object System.Drawing.PointF(128,190)),
        [System.Drawing.Color]::FromArgb(255,154,91,47),
        [System.Drawing.Color]::FromArgb(255,92,48,18)
    )
    $poopPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255,62,30,8), 4)
    $g.FillEllipse($poopBrush, 68, 134, 120, 56)
    $g.DrawEllipse($poopPen, 68, 134, 120, 56)
    $g.FillEllipse($poopBrush, 82, 102, 92, 48)
    $g.DrawEllipse($poopPen, 82, 102, 92, 48)
    $g.FillEllipse($poopBrush, 100, 74, 56, 40)
    $g.DrawEllipse($poopPen, 100, 74, 56, 40)
    $tipPts = @(
        (New-Object System.Drawing.PointF(128,54)),
        (New-Object System.Drawing.PointF(146,84)),
        (New-Object System.Drawing.PointF(110,84))
    )
    $g.FillPolygon($poopBrush, $tipPts)

    # Cute eyes
    $white = [System.Drawing.Brushes]::White
    $dark  = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255,15,23,42))
    $g.FillEllipse($white, 102, 128, 18, 18)
    $g.FillEllipse($white, 136, 128, 18, 18)
    $g.FillEllipse($dark, 108, 133, 9, 9)
    $g.FillEllipse($dark, 140, 133, 9, 9)

    # Bold red prohibition sign
    $banPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(255,239,68,68), 20)
    $banPen.StartCap = [System.Drawing.Drawing2D.LineCap]::Round
    $banPen.EndCap   = [System.Drawing.Drawing2D.LineCap]::Round
    $g.DrawEllipse($banPen, 38, 38, 180, 180)
    $g.DrawLine($banPen, 66, 66, 190, 190)

    $g.Dispose()
    return $bmp
}

function Write-IcoFile([string]$OutPath, [int[]]$Sizes) {
    $pngStreams = @()
    foreach ($sz in $Sizes) {
        $bmp = New-NoPoopBitmap $sz
        $ms  = New-Object System.IO.MemoryStream
        $bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
        $bmp.Dispose()
        $pngStreams += ,$ms.ToArray()
        $ms.Dispose()
    }

    $fs = [System.IO.File]::Create($OutPath)
    $bw = New-Object System.IO.BinaryWriter($fs)
    # ICONDIR header
    $bw.Write([UInt16]0)
    $bw.Write([UInt16]1)
    $bw.Write([UInt16]$Sizes.Count)

    $offset = 6 + (16 * $Sizes.Count)
    for ($i = 0; $i -lt $Sizes.Count; $i++) {
        $sz = $Sizes[$i]
        $dim = if ($sz -ge 256) { [byte]0 } else { [byte]$sz }
        $bytes = $pngStreams[$i]
        $bw.Write($dim)
        $bw.Write($dim)
        $bw.Write([byte]0)
        $bw.Write([byte]0)
        $bw.Write([UInt16]1)
        $bw.Write([UInt16]32)
        $bw.Write([UInt32]$bytes.Length)
        $bw.Write([UInt32]$offset)
        $offset += $bytes.Length
    }
    foreach ($bytes in $pngStreams) { $bw.Write($bytes) }
    $bw.Close()
    $fs.Close()
}

Write-Host "1. Generating custom icon: $IcoOut ..."
Write-IcoFile -OutPath $IcoOut -Sizes @(256, 64, 32)

# 2. Compile standalone native Windows WPF EXE via built-in .NET 4.8 csc.exe
$csc = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
$wpfDir = "C:\Windows\Microsoft.NET\Framework64\v4.0.30319\WPF"
if (-not (Test-Path $csc)) { throw "csc.exe not found at $csc" }

Write-Host "2. Compiling native standalone Windows executable: $ExeOut ..."
$args = @(
    "/nologo",
    "/target:winexe",
    "/optimize+",
    "/utf8output",
    "/win32icon:`"$IcoOut`"",
    "/out:`"$ExeOut`"",
    "/r:`"$wpfDir\PresentationFramework.dll`"",
    "/r:`"$wpfDir\PresentationCore.dll`"",
    "/r:`"$wpfDir\WindowsBase.dll`"",
    "/r:System.Xaml.dll",
    "/r:System.Xml.dll",
    "/r:System.Core.dll",
    "/r:System.Windows.Forms.dll",
    "/r:System.Drawing.dll",
    "/r:System.Web.dll",
    "`"$SrcCs`""
)
$p = Start-Process -FilePath $csc -ArgumentList ($args -join " ") -NoNewWindow -Wait -PassThru
if ($p.ExitCode -ne 0) { throw "csc.exe compilation failed with exit code $($p.ExitCode)" }

# 3. Package macOS .app bundle into dist/AI-NoPoop-macOS.zip
Write-Host "3. Packaging macOS .app bundle into dist/AI-NoPoop-macOS.zip ..."
$macStage = Join-Path $Dist "_mac_stage"
if (Test-Path $macStage) { Remove-Item $macStage -Recurse -Force }
$appRoot = Join-Path $macStage "AI-NoPoop.app"
New-Item -ItemType Directory -Path "$appRoot\Contents\MacOS" -Force | Out-Null
New-Item -ItemType Directory -Path "$appRoot\Contents\Resources\assets" -Force | Out-Null

$plist = @"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>AI-NoPoop</string>
    <key>CFBundleDisplayName</key><string>AI-NoPoop</string>
    <key>CFBundleIdentifier</key><string>com.daguov6.ainopoop</string>
    <key>CFBundleVersion</key><string>1.4.0</string>
    <key>CFBundleShortVersionString</key><string>1.4.0</string>
    <key>CFBundleExecutable</key><string>AI-NoPoop</string>
    <key>CFBundlePackageType</key><string>APPL</string>
</dict>
</plist>
"@
[System.IO.File]::WriteAllText("$appRoot\Contents\Info.plist", ($plist -replace "`r`n", "`n"), (New-Object System.Text.UTF8Encoding($false)))

$macLauncher = @"
#!/usr/bin/env bash
DIR="`$(cd "`$(dirname "`$0")/../Resources" && pwd)"
chmod +x "`$DIR/ai_nopoop_mac.sh"
osascript -e "tell application \"Terminal\" to do script \"cd '`$DIR' && ./ai_nopoop_mac.sh\"" -e "tell application \"Terminal\" to activate"
"@
[System.IO.File]::WriteAllText("$appRoot\Contents\MacOS\AI-NoPoop", ($macLauncher -replace "`r`n", "`n"), (New-Object System.Text.UTF8Encoding($false)))

Copy-Item (Join-Path $Root "ai_nopoop_mac.sh") "$appRoot\Contents\Resources\ai_nopoop_mac.sh" -Force
Copy-Item (Join-Path $Root "assets\logo.svg") "$appRoot\Contents\Resources\assets\logo.svg" -Force

$macZip = Join-Path $Dist "AI-NoPoop-macOS.zip"
if (Test-Path $macZip) { Remove-Item $macZip -Force }
Compress-Archive -Path $appRoot -DestinationPath $macZip -Force
Remove-Item $macStage -Recurse -Force

# 4. Output SHA256 checksums
Write-Host "`n=== BUILD ARTIFACTS & SHA256 ==="
foreach ($f in @($ExeOut, $macZip)) {
    $fi = Get-Item $f
    $hash = (Get-FileHash $f -Algorithm SHA256).Hash
    Write-Output ("{0} | {1} KB | SHA256: {2}" -f $fi.Name, [math]::Round($fi.Length/1KB, 1), $hash)
}
