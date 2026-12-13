Add-Type -AssemblyName System.Drawing

$dir = $PSScriptRoot
$html = Join-Path (Split-Path $dir) 'wechat-group-chat.html'
$map = Get-Content (Join-Path $dir 'map.json') -Raw -Encoding UTF8 | ConvertFrom-Json

# crop table: side ratio of original width, top offset ratio
$crop = @{
    'xuzhixia'   = @(0.84, 0.044)
    'jiangye'    = @(1.00, 0.00)
    'chenxiao'   = @(1.00, 0.00)
    'linxiaoran' = @(1.00, 0.00)
    'zhaokai'    = @(1.00, 0.00)
    'zhouyutong' = @(1.00, 0.00)
    'wuhang'     = @(1.00, 0.00)
    'suman'      = @(1.00, 0.00)
}

$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$lines = @()

foreach ($p in $map.PSObject.Properties) {
    $key = $p.Name
    $file = Get-ChildItem -Path $dir -Filter ($key + '*.jpg') | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $file) { throw "missing image for $key" }

    $img = [System.Drawing.Image]::FromFile($file.FullName)
    $ratio = $crop[$key][0]
    $top = $crop[$key][1]

    $side = [int]($img.Width * $ratio)
    $sx = [int](($img.Width - $side) / 2)
    $sy = [int]($img.Height * $top)

    $bmp = New-Object System.Drawing.Bitmap 160, 160
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
    $dst = New-Object System.Drawing.Rectangle 0, 0, 160, 160
    $src = New-Object System.Drawing.Rectangle $sx, $sy, $side, $side
    $g.DrawImage($img, $dst, $src, [System.Drawing.GraphicsUnit]::Pixel)
    $g.Dispose()

    $ep = New-Object System.Drawing.Imaging.EncoderParameters(1)
    $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]84)
    $ms = New-Object System.IO.MemoryStream
    $bmp.Save($ms, $codec, $ep)
    $b64 = [Convert]::ToBase64String($ms.ToArray())

    $prevDir = Join-Path $dir 'preview'
    if (-not (Test-Path $prevDir)) { New-Item -ItemType Directory -Path $prevDir | Out-Null }
    $bmp.Save((Join-Path $prevDir ($key + '.png')), [System.Drawing.Imaging.ImageFormat]::Png)

    $bmp.Dispose(); $img.Dispose(); $ms.Dispose(); $ep.Dispose()
    $lines += "  '$($p.Value)': 'data:image/jpeg;base64,$b64',"
    Write-Output ("$($p.Value) <- " + $file.Name + "  " + [math]::Round($b64.Length / 1024, 1) + " KB")
}

$block = "const AVATAR_IMG = {`r`n" + ($lines -join "`r`n") + "`r`n};"

$raw = [System.IO.File]::ReadAllText($html, [System.Text.Encoding]::UTF8)
$pattern = 'const AVATAR_IMG = \{[\s\S]*?\n\};'
if ($raw -notmatch $pattern) { throw 'AVATAR_IMG block not found' }
$raw = [regex]::Replace($raw, $pattern, { param($m) $block })
[System.IO.File]::WriteAllText($html, $raw, (New-Object System.Text.UTF8Encoding($false)))
Write-Output ("injected " + $lines.Count)
