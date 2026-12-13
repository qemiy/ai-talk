param([string]$src, [string]$key, [int]$thresh = 244, [double]$zoom = 1.0)
Add-Type -AssemblyName System.Drawing

$img = [System.Drawing.Image]::FromFile($src)
$bmpSrc = New-Object System.Drawing.Bitmap $img
$imgW = $bmpSrc.Width
$imgH = $bmpSrc.Height

function IsInk([System.Drawing.Color]$c) {
    return ($c.R -lt $thresh -or $c.G -lt $thresh -or $c.B -lt $thresh)
}

# find bounds of the illustration, skipping the bottom-right watermark area
$minX = $imgW; $maxX = -1; $minY = $imgH; $maxY = -1
$step = 2
for ($y = 0; $y -lt $imgH; $y += $step) {
    for ($x = 0; $x -lt $imgW; $x += $step) {
        if ($x -gt $imgW * 0.72 -and $y -gt $imgH * 0.88) { continue }
        if (IsInk $bmpSrc.GetPixel($x, $y)) {
            if ($x -lt $minX) { $minX = $x }
            if ($x -gt $maxX) { $maxX = $x }
            if ($y -lt $minY) { $minY = $y }
            if ($y -gt $maxY) { $maxY = $y }
        }
    }
}

$bw = $maxX - $minX
$bh = $maxY - $minY
$side = [int]([math]::Max($bw, $bh) * 1.01 * $zoom)
$cx = [int](($minX + $maxX) / 2)
$cy = [int](($minY + $maxY) / 2)
if ($side -gt $imgW) { $side = $imgW }
if ($side -gt $imgH) { $side = $imgH }
$sx = [int]($cx - $side / 2)
$sy = [int]($cy - $side / 2)
if ($sx -lt 0) { $sx = 0 }
if ($sy -lt 0) { $sy = 0 }
if ($sx -gt ($imgW - $side)) { $sx = $imgW - $side }
if ($sy -gt ($imgH - $side)) { $sy = $imgH - $side }

Write-Output ("src ${imgW}x${imgH}  bbox $minX,$minY - $maxX,$maxY  side=$side  crop=$sx,$sy")

$bmp = New-Object System.Drawing.Bitmap 512, 512
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$dst = New-Object System.Drawing.Rectangle 0, 0, 512, 512
$srcRect = New-Object System.Drawing.Rectangle $sx, $sy, $side, $side
$g.DrawImage($img, $dst, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
$g.Dispose()

$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$ep = New-Object System.Drawing.Imaging.EncoderParameters(1)
$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]92)

$out = Join-Path $PSScriptRoot ($key + '_2.jpg')
$bmp.Save($out, $codec, $ep)
$bmp.Dispose(); $img.Dispose(); $bmpSrc.Dispose(); $ep.Dispose()
Write-Output ("saved " + $out)
