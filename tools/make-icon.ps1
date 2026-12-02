# Draws the app logo and writes TobiiGameToggle.ico (16, 32, 48, 256 px, PNG-compressed).
Add-Type -AssemblyName System.Drawing
$out = Join-Path (Split-Path $PSScriptRoot) 'TobiiGameToggle.ico'

function New-LogoPng([int]$size) {
    $bmp = [Drawing.Bitmap]::new($size, $size)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $s = $size / 256.0
    $g.ScaleTransform($s, $s)

    $bg = [Drawing.Drawing2D.GraphicsPath]::new()
    $r = 56; $d = $r * 2
    $bg.AddArc(0, 0, $d, $d, 180, 90); $bg.AddArc(256 - $d, 0, $d, $d, 270, 90)
    $bg.AddArc(256 - $d, 256 - $d, $d, $d, 0, 90); $bg.AddArc(0, 256 - $d, $d, $d, 90, 90); $bg.CloseFigure()
    $g.FillPath([Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(255, 11, 26, 46)), $bg)

    # Eye, mid-blink: flattened upper lid, iris partly hidden under it
    $eye = [Drawing.Drawing2D.GraphicsPath]::new()
    $eye.AddBezier(28, 128, 70, 104, 186, 104, 228, 128)
    $eye.AddBezier(228, 128, 186, 194, 70, 194, 28, 128)
    $eye.CloseFigure()
    $g.SetClip($eye)
    $g.FillEllipse([Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(255, 34, 184, 224)), 86, 92, 84, 84)
    $g.FillEllipse([Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(255, 5, 10, 20)), 110, 116, 36, 36)
    if ($size -ge 48) { $g.FillEllipse([Drawing.Brushes]::White, 134, 118, 14, 14) }
    $g.ResetClip()

    $cyan = [Drawing.Color]::FromArgb(255, 127, 243, 255)
    $pen = [Drawing.Pen]::new($cyan, [float]$(if ($size -le 32) { 18 } else { 12 }))
    $pen.LineJoin = 'Round'
    $g.DrawPath($pen, $eye)
    if ($size -ge 32) {
        $lash = [Drawing.Pen]::new($cyan, [float]$(if ($size -le 32) { 14 } else { 10 }))
        $lash.StartCap = 'Round'; $lash.EndCap = 'Round'
        $g.DrawLine($lash, 78, 113, 70, 96); $g.DrawLine($lash, 128, 107, 128, 88); $g.DrawLine($lash, 178, 113, 186, 96)
    }
    $g.Dispose()

    $ms = [IO.MemoryStream]::new()
    $bmp.Save($ms, [Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    return , $ms.ToArray()
}

$sizes = 16, 32, 48, 256
$images = foreach ($sz in $sizes) { , (New-LogoPng $sz) }

$fs = [IO.File]::Create($out)
$bw = [IO.BinaryWriter]::new($fs)
$bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]$sizes.Count)
$offset = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $sz = $sizes[$i]; $len = $images[$i].Length
    $bw.Write([byte]($(if ($sz -ge 256) { 0 } else { $sz }))); $bw.Write([byte]($(if ($sz -ge 256) { 0 } else { $sz })))
    $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([uint16]1); $bw.Write([uint16]32)
    $bw.Write([uint32]$len); $bw.Write([uint32]$offset)
    $offset += $len
}
foreach ($img in $images) { $bw.Write($img) }
$bw.Close()
Write-Host "Wrote $out"
