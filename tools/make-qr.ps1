# Draws the branded EMS BOX QR code (PNG for print + SVG for designers) from qr-matrix.txt.
# The matrix encodes https://fastfitos.github.io/EmsBox-QR-Scanner/ with error correction H.
param([int]$Width = 2400)
Add-Type -AssemblyName System.Drawing
$root  = Split-Path $PSScriptRoot -Parent
$rows  = Get-Content (Join-Path $PSScriptRoot 'qr-matrix.txt') | Where-Object { $_.Trim() }
$n     = $rows.Count
$logoP = Join-Path $root 'assets\logo.png'
$outD  = Join-Path $root 'qr'
New-Item -ItemType Directory -Force $outD | Out-Null

$red = '#d32f2f'; $ink = '#111111'
$W = $Width; $pad = [double]$W * 70 / 1200; $quiet = 4
$cell = ($W - 2 * $pad) / ($n + 2 * $quiet)
$H = [int]($W + $W * 230 / 1200)
$ox = $pad + $quiet * $cell; $oy = $ox
function InFinder($r, $c) { ($r -lt 7 -and $c -lt 7) -or ($r -lt 7 -and $c -ge $n - 7) -or ($r -ge $n - 7 -and $c -lt 7) }
$box = [math]::Round($n * 0.26) * $cell
$bx = $ox + ($n * $cell - $box) / 2; $by = $oy + ($n * $cell - $box) / 2
$ins = $box * 0.08
$pw = $W * 640 / 1200; $ph = $W * 130 / 1200; $px = ($W - $pw) / 2; $py = $W + $W * 40 / 1200
$frame = $W * 22 / 1200; $frameR = $W * 48 / 1200
$label = 'SCAN ME  |  ' + [string]::new([char[]](0x0627,0x0645,0x0633,0x062D,0x0020,0x0627,0x0644,0x0631,0x0645,0x0632))

# ---------- PNG ----------
function RoundPath($x, $y, $w, $h, $r) {
  # cast to [single] so .NET picks the float overload (the int one rounds and skews the corners)
  [single]$x = $x; [single]$y = $y; [single]$w = $w; [single]$h = $h; [single]$d = 2 * $r
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $p.AddArc($x, $y, $d, $d, [single]180, [single]90); $p.AddArc([single]($x + $w - $d), $y, $d, $d, [single]270, [single]90)
  $p.AddArc([single]($x + $w - $d), [single]($y + $h - $d), $d, $d, [single]0, [single]90); $p.AddArc($x, [single]($y + $h - $d), $d, $d, [single]90, [single]90)
  $p.CloseFigure(); $p
}
$bmp = New-Object System.Drawing.Bitmap $W, $H
$bmp.SetResolution(300, 300)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'; $g.InterpolationMode = 'HighQualityBicubic'; $g.TextRenderingHint = 'AntiAliasGridFit'
$cRed = [System.Drawing.ColorTranslator]::FromHtml($red); $cInk = [System.Drawing.ColorTranslator]::FromHtml($ink)
$bRed = New-Object System.Drawing.SolidBrush $cRed; $bInk = New-Object System.Drawing.SolidBrush $cInk; $bW = [System.Drawing.Brushes]::White
$g.Clear([System.Drawing.Color]::White)
$pen = New-Object System.Drawing.Pen $cRed, $frame
$g.DrawPath($pen, (RoundPath ($frame/2) ($frame/2) ($W - $frame) ($W - $frame) $frameR))
$g.SmoothingMode = 'None'
for ($r = 0; $r -lt $n; $r++) { for ($c = 0; $c -lt $n; $c++) {
  if ($rows[$r][$c] -eq '1' -and -not (InFinder $r $c)) {
    $g.FillRectangle($bInk, [single]($ox + $c * $cell), [single]($oy + $r * $cell), [single]($cell + 0.6), [single]($cell + 0.6)) } } }
$g.SmoothingMode = 'AntiAlias'
foreach ($f in @(@(0,0), @(0,($n-7)), @(($n-7),0))) {
  $x = $ox + $f[1] * $cell; $y = $oy + $f[0] * $cell
  $g.FillPath($bRed, (RoundPath $x $y (7*$cell) (7*$cell) (1.6*$cell)))
  $g.FillPath($bW,   (RoundPath ($x+$cell) ($y+$cell) (5*$cell) (5*$cell) (1.1*$cell)))
  $g.FillPath($bInk, (RoundPath ($x+2*$cell) ($y+2*$cell) (3*$cell) (3*$cell) (0.8*$cell)))
}
$g.FillPath($bW, (RoundPath $bx $by $box $box (2*$cell)))
$logo = [System.Drawing.Image]::FromFile($logoP)
$g.DrawImage($logo, [single]($bx + $ins), [single]($by + $ins), [single]($box - 2*$ins), [single]($box - 2*$ins))
$g.FillPath($bRed, (RoundPath $px $py $pw $ph ($ph/2)))
$font = New-Object System.Drawing.Font 'Segoe UI', ([single]($W * 54 / 1200)), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
$sf = New-Object System.Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
$g.DrawString($label, $font, $bW, (New-Object System.Drawing.RectangleF ([single]$px), ([single]$py), ([single]$pw), ([single]$ph)), $sf)
$pngPath = Join-Path $outD 'emsbox-qr.png'
$bmp.Save($pngPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose(); $logo.Dispose()

# ---------- SVG (vector, scales to any print size) ----------
$S = 1200; $sc = $S / $W
$f2 = { param($v) ([double]$v * $sc).ToString('0.##', [Globalization.CultureInfo]::InvariantCulture) }
$sb = New-Object System.Text.StringBuilder
[void]$sb.Append("<svg xmlns=`"http://www.w3.org/2000/svg`" viewBox=`"0 0 $S $([int]($H*$sc))`" width=`"$S`" height=`"$([int]($H*$sc))`">`n")
[void]$sb.Append("<rect width=`"100%`" height=`"100%`" fill=`"#fff`"/>`n")
[void]$sb.Append("<rect x=`"$(& $f2 ($frame/2))`" y=`"$(& $f2 ($frame/2))`" width=`"$(& $f2 ($W-$frame))`" height=`"$(& $f2 ($W-$frame))`" rx=`"$(& $f2 $frameR)`" fill=`"none`" stroke=`"$red`" stroke-width=`"$(& $f2 $frame)`"/>`n")
[void]$sb.Append("<path fill=`"$ink`" shape-rendering=`"crispEdges`" d=`"")
for ($r = 0; $r -lt $n; $r++) { for ($c = 0; $c -lt $n; $c++) {
  if ($rows[$r][$c] -eq '1' -and -not (InFinder $r $c)) { [void]$sb.Append("M$(& $f2 ($ox+$c*$cell)) $(& $f2 ($oy+$r*$cell))h$(& $f2 $cell)v$(& $f2 $cell)h-$(& $f2 $cell)z") } } }
[void]$sb.Append("`"/>`n")
foreach ($f in @(@(0,0), @(0,($n-7)), @(($n-7),0))) {
  $x = $ox + $f[1] * $cell; $y = $oy + $f[0] * $cell
  [void]$sb.Append("<rect x=`"$(& $f2 $x)`" y=`"$(& $f2 $y)`" width=`"$(& $f2 (7*$cell))`" height=`"$(& $f2 (7*$cell))`" rx=`"$(& $f2 (1.6*$cell))`" fill=`"$red`"/>")
  [void]$sb.Append("<rect x=`"$(& $f2 ($x+$cell))`" y=`"$(& $f2 ($y+$cell))`" width=`"$(& $f2 (5*$cell))`" height=`"$(& $f2 (5*$cell))`" rx=`"$(& $f2 (1.1*$cell))`" fill=`"#fff`"/>")
  [void]$sb.Append("<rect x=`"$(& $f2 ($x+2*$cell))`" y=`"$(& $f2 ($y+2*$cell))`" width=`"$(& $f2 (3*$cell))`" height=`"$(& $f2 (3*$cell))`" rx=`"$(& $f2 (0.8*$cell))`" fill=`"$ink`"/>`n")
}
$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($logoP))
[void]$sb.Append("<rect x=`"$(& $f2 $bx)`" y=`"$(& $f2 $by)`" width=`"$(& $f2 $box)`" height=`"$(& $f2 $box)`" rx=`"$(& $f2 (2*$cell))`" fill=`"#fff`"/>`n")
[void]$sb.Append("<image x=`"$(& $f2 ($bx+$ins))`" y=`"$(& $f2 ($by+$ins))`" width=`"$(& $f2 ($box-2*$ins))`" height=`"$(& $f2 ($box-2*$ins))`" href=`"data:image/png;base64,$b64`"/>`n")
[void]$sb.Append("<rect x=`"$(& $f2 $px)`" y=`"$(& $f2 $py)`" width=`"$(& $f2 $pw)`" height=`"$(& $f2 $ph)`" rx=`"$(& $f2 ($ph/2))`" fill=`"$red`"/>`n")
[void]$sb.Append("<text x=`"600`" y=`"$(& $f2 ($py+$ph/2))`" fill=`"#fff`" font-family=`"Segoe UI, Arial, sans-serif`" font-weight=`"700`" font-size=`"54`" text-anchor=`"middle`" dominant-baseline=`"central`">$label</text>`n</svg>`n")
$svgPath = Join-Path $outD 'emsbox-qr.svg'
[IO.File]::WriteAllText($svgPath, $sb.ToString(), (New-Object Text.UTF8Encoding $false))
"PNG: $pngPath"; "SVG: $svgPath"
