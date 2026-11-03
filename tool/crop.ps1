# Crops (and optionally upscales) a region of an image, for reading timetable
# details at full resolution.
# Usage: powershell -File tool/crop.ps1 <image> <out.png> <x> <y> <width> <height> [scale]
param(
  [Parameter(Mandatory)] [string]$Image,
  [Parameter(Mandatory)] [string]$Out,
  [int]$X, [int]$Y, [int]$Width, [int]$Height,
  [double]$Scale = 1.0
)
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Bitmap]::FromFile((Resolve-Path $Image).Path)
$rect = [System.Drawing.Rectangle]::Intersect(
  (New-Object System.Drawing.Rectangle $X, $Y, $Width, $Height),
  (New-Object System.Drawing.Rectangle 0, 0, $src.Width, $src.Height))
if ($rect.Width -le 0 -or $rect.Height -le 0) { throw "Region is outside the $($src.Width)x$($src.Height) image" }
$dst = New-Object System.Drawing.Bitmap ([int]($rect.Width * $Scale)), ([int]($rect.Height * $Scale))
$g = [System.Drawing.Graphics]::FromImage($dst)
$g.InterpolationMode = 'HighQualityBicubic'
$g.DrawImage($src, (New-Object System.Drawing.Rectangle 0, 0, $dst.Width, $dst.Height), $rect, 'Pixel')
$dst.Save($Out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $dst.Dispose(); $src.Dispose()
