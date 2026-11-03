# OCRs an image with the built-in Windows OCR engine and prints the words with
# their bounding boxes as JSON: [{"t": "07:35", "x": 41, "y": 1031, "w": 52, "h": 18}, ...]
#
# Usage: powershell -File tool/ocr.ps1 <image> [scale]
#   scale: upscales the image first, which helps with small timetable digits.
param([Parameter(Mandatory)] [string]$Image, [double]$Scale = 1.0)
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]

$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
  $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
} | Select-Object -First 1
function Await($op, [Type]$type) {
  $task = $asTask.MakeGenericMethod($type).Invoke($null, @($op))
  $task.Wait() | Out-Null
  $task.Result
}

$path = (Resolve-Path $Image).Path
Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Image]::FromFile($path)
# The OCR engine rejects images above MaxImageDimension (10000 px).
$Scale = [Math]::Min($Scale, 9999 / [Math]::Max($src.Width, $src.Height))
if ([Math]::Abs($Scale - 1.0) -lt 0.01) { $Scale = 1.0; $src.Dispose() }
if ($Scale -ne 1.0) {
  $bmp = New-Object System.Drawing.Bitmap ([int]($src.Width * $Scale)), ([int]($src.Height * $Scale))
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.DrawImage($src, 0, 0, $bmp.Width, $bmp.Height)
  $path = Join-Path $env:TEMP ("ocr_" + [guid]::NewGuid() + ".png")
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose(); $src.Dispose()
}

$file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($path)) ([Windows.Storage.StorageFile])
$stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
$decoder = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
$bitmap = Await ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])

$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
$result = Await ($engine.RecognizeAsync($bitmap)) ([Windows.Media.Ocr.OcrResult])

$words = foreach ($line in $result.Lines) {
  foreach ($w in $line.Words) {
    $r = $w.BoundingRect
    [ordered]@{ t = $w.Text; x = [int]($r.X / $Scale); y = [int]($r.Y / $Scale); w = [int]($r.Width / $Scale); h = [int]($r.Height / $Scale) }
  }
}
$stream.Dispose()
$words | ConvertTo-Json -Compress
