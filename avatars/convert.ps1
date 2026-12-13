param([string]$src)
Add-Type -AssemblyName System.Drawing

$img = [System.Drawing.Image]::FromFile($src)
$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$ep = New-Object System.Drawing.Imaging.EncoderParameters(1)
$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [long]92)

$out = Join-Path $PSScriptRoot 'xuzhixia_2.jpg'
$img.Save($out, $codec, $ep)
$img.Dispose(); $ep.Dispose()
Write-Output ("saved " + $out + " " + (Get-Item $out).Length)
