# Generates the demo photo kit: proof-of-purchase receipts and illustrated problem photos.
# Usage: powershell -File make-photos.ps1 -OutDir <folder>
param([string]$OutDir = "$PSScriptRoot\..\..\demo-kit\photos")
Add-Type -AssemblyName System.Drawing
New-Item -ItemType Directory -Force $OutDir | Out-Null
$rnd = New-Object System.Random 7

function C($r, $g, $b, $a = 255) { [System.Drawing.Color]::FromArgb($a, $r, $g, $b) }
function Br($c) { New-Object System.Drawing.SolidBrush $c }
function Pn($c, $w) { New-Object System.Drawing.Pen $c, $w }
function F($name, $size, $bold = $false) {
    $style = if ($bold) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    New-Object System.Drawing.Font $name, $size, $style
}
function New-Canvas($w, $h) {
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAlias'
    return @($bmp, $g)
}
function Save($bmp, $g, $name) {
    $path = Join-Path $OutDir $name
    $codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
    $ep = New-Object System.Drawing.Imaging.EncoderParameters 1
    $ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality), 90L
    $bmp.Save($path, $codec, $ep); $g.Dispose(); $bmp.Dispose()
    Write-Output $name
}
# Concrete-floor background with subtle noise, like a photo taken on site.
function Floor($g, $w, $h) {
    $lg = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle 0, 0, $w, $h), (C 178 176 170), (C 128 126 120), 90
    $g.FillRectangle($lg, 0, 0, $w, $h)
    for ($i = 0; $i -lt 2500; $i++) {
        $v = $rnd.Next(90, 200)
        $g.FillRectangle((Br (C $v $v ($v - 5) 60)), $rnd.Next(0, $w), $rnd.Next(0, $h), 2, 2)
    }
}
# A generator enclosure in GenWatt green with vents, label and fuel cap.
function Generator($g, $x, $y, $w, $h, $label) {
    $g.FillRectangle((Br (C 40 40 40 90)), $x + 12, $y + $h - 6, $w, 24)                     # shadow
    $lg = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle $x, $y, $w, $h), (C 64 120 70), (C 36 78 44), 90
    $g.FillRectangle($lg, $x, $y, $w, $h)
    $g.DrawRectangle((Pn (C 20 45 25) 3), $x, $y, $w, $h)
    for ($i = 0; $i -lt 7; $i++) { $g.FillRectangle((Br (C 25 50 30)), $x + $w - 170, $y + 40 + $i * 18, 140, 7) }   # vents
    $g.FillRectangle((Br (C 235 235 225)), $x + 30, $y + 30, 230, 60)                          # label
    $g.DrawString("GenWatt", (F 'Arial' 20 $true), (Br (C 30 70 40)), $x + 40, $y + 34)
    $g.DrawString($label, (F 'Arial' 12), (Br (C 40 40 40)), $x + 42, $y + 64)
    $g.FillRectangle((Br (C 70 70 70)), $x - 10, $y + $h - 10, 30, 14)                         # feet
    $g.FillRectangle((Br (C 70 70 70)), $x + $w - 20, $y + $h - 10, 30, 14)
}
function Stamp($g, $text, $w, $h) {
    $g.DrawString($text, (F 'Consolas' 11), (Br (C 255 255 255 200)), $w - 200, $h - 26)
}

# ---------- Receipts ----------
function Receipt($file, $shop, $addr, $inv, $date, $lines, $total, $angle) {
    $W = 900; $H = 1100
    $bmp, $g = New-Canvas $W $H
    $g.Clear((C 92 74 58))                                                                     # wooden desk
    for ($i = 0; $i -lt 60; $i++) { $g.DrawLine((Pn (C 80 63 48 120) 2), 0, $i * 19, $W, $i * 19 + $rnd.Next(-6, 6)) }
    $g.TranslateTransform(450, 550); $g.RotateTransform($angle); $g.TranslateTransform(-310, -470)
    $g.FillRectangle((Br (C 0 0 0 70)), 10, 12, 620, 940)
    $g.FillRectangle((Br (C 250 249 244)), 0, 0, 620, 940)
    $ink = Br (C 30 30 35)
    $g.DrawString($shop, (F 'Arial' 22 $true), $ink, 40, 40)
    $g.DrawString($addr, (F 'Arial' 11), $ink, 42, 80)
    $g.DrawString("INVOICE  $inv", (F 'Consolas' 14 $true), $ink, 40, 140)
    $g.DrawString("Date: $date", (F 'Consolas' 13), $ink, 40, 170)
    $g.DrawLine((Pn (C 60 60 60) 1), 40, 210, 580, 210)
    $g.DrawString("QTY  DESCRIPTION                 AMOUNT", (F 'Consolas' 12 $true), $ink, 40, 222)
    $y = 260
    foreach ($l in $lines) { $g.DrawString($l, (F 'Consolas' 12), $ink, 40, $y); $y += 32 }
    $g.DrawLine((Pn (C 60 60 60) 1), 40, $y + 10, 580, $y + 10)
    $g.DrawString("TOTAL", (F 'Consolas' 15 $true), $ink, 40, $y + 25)
    $g.DrawString($total, (F 'Consolas' 15 $true), $ink, 440, $y + 25)
    $g.DrawString("Paid by card ****4821", (F 'Consolas' 11), $ink, 40, $y + 70)
    $g.DrawString("Warranty: 24 months from purchase date.", (F 'Arial' 10), $ink, 40, 860)
    $g.DrawString("Thank you for your business!", (F 'Arial' 12 $true), $ink, 40, 885)
    Save $bmp $g $file
}
Receipt "01-receipt-genwatt-diesel-10kw.jpg" "POWERHOUSE SUPPLY CO." "1450 Industrial Pkwy, Austin TX" "INV-20931" "2026-03-14" @(
    "1    GenWatt Diesel 10kW         8,450.00", "     Standby generator", "1    Transfer switch kit           620.00", "1    Delivery                      150.00") '$ 9,220.00' -3
Receipt "02-receipt-genwatt-propane-500kw.jpg" "NORTHGRID EQUIPMENT" "88 Harbor Road, Portland OR" "NG-55017" "2025-11-02" @(
    "1    GenWatt Propane 500kW      96,300.00", "     Industrial generator", "1    Installation: Industrial  12,800.00") '$109,100.00' 2
Receipt "03-receipt-genwatt-gasoline-300kw.jpg" "VOLTLINE DISTRIBUTION" "12 Rue du Port, Montreal QC" "VL-2026-0412" "2026-01-22" @(
    "1    GenWatt Gasoline 300kW     54,900.00", "1    SLA: Gold (1 year)          4,200.00", "     Shipping                      390.00") '$ 59,490.00' -1.5

# ---------- Problem photos ----------
$W = 1000; $H = 750

# Fuel leak: dark fuel running down from the tank and pooling on the floor.
$bmp, $g = New-Canvas $W $H; Floor $g $W $H
Generator $g 180 170 640 380 "Diesel 10kW standby"
$g.FillRectangle((Br (C 120 120 120)), 230, 120, 140, 50); $g.DrawString("FUEL", (F 'Arial' 16 $true), (Br (C 20 20 20)), 265, 132)
$fuel = Br (C 45 32 12 215)
$g.FillRectangle($fuel, 290, 170, 16, 300)
foreach ($d in 0..4) { $g.FillEllipse($fuel, 286 + $rnd.Next(-3, 4), 470 + $d * 22, 22, 18) }
$g.FillEllipse((Br (C 40 28 10 225)), 170, 575, 330, 95)
$g.FillEllipse((Br (C 160 140 110 60)), 230, 590, 120, 25)                                    # sheen
Stamp $g "2026-12-08 09:14" $W $H
Save $bmp $g "10-problem-fuel-leak.jpg"

# Burnt wiring: open electrical panel with scorched, melted cables.
$bmp, $g = New-Canvas $W $H; $g.Clear((C 70 74 72))
$g.FillRectangle((Br (C 205 205 200)), 150, 90, 700, 580); $g.DrawRectangle((Pn (C 90 90 90) 6), 150, 90, 700, 580)
for ($i = 0; $i -lt 6; $i++) { $g.FillRectangle((Br (C 40 40 40)), 220 + $i * 95, 140, 60, 110) }   # breakers
$cols = @((C 200 30 30), (C 30 60 200), (C 40 40 40), (C 230 200 40), (C 40 150 60))
for ($i = 0; $i -lt 5; $i++) {
    $p = Pn $cols[$i] 14; $p.StartCap = 'Round'; $p.EndCap = 'Round'
    $g.DrawBezier($p, 250 + $i * 110, 250, 260 + $i * 100, 380, 420 + $i * 30, 430, 450 + $i * 50, 640)
}
$g.FillEllipse((Br (C 20 15 10 230)), 360, 330, 260, 190)                                   # scorch
$g.FillEllipse((Br (C 60 35 15 200)), 400, 360, 170, 120)
$g.FillEllipse((Br (C 255 140 30 120)), 455, 395, 55, 40)
for ($i = 0; $i -lt 8; $i++) { $g.DrawLine((Pn (C 200 160 120) 3), 470, 420, 470 + $rnd.Next(-80, 80), 420 + $rnd.Next(-70, 70)) }  # exposed copper
$g.DrawString("ELECTRICAL PANEL - GenWatt", (F 'Arial' 14 $true), (Br (C 60 60 60)), 170, 100)
Stamp $g "2026-12-08 10:02" $W $H
Save $bmp $g "11-problem-burnt-wiring.jpg"

# Controller fault: cracked control display showing an error code.
$bmp, $g = New-Canvas $W $H; Floor $g $W $H
$g.FillRectangle((Br (C 50 95 58)), 100, 80, 800, 600)
$g.FillRectangle((Br (C 35 35 38)), 220, 160, 560, 380); $g.DrawRectangle((Pn (C 15 15 15) 8), 220, 160, 560, 380)
$g.FillRectangle((Br (C 30 60 90)), 260, 200, 480, 240)
$g.DrawString("ERR 47", (F 'Consolas' 54 $true), (Br (C 255 70 60)), 330, 240)
$g.DrawString("CONTROLLER FAULT", (F 'Consolas' 20 $true), (Br (C 255 200 80)), 340, 340)
$crack = Pn (C 235 240 245 230) 3
$g.DrawLines($crack, [System.Drawing.Point[]]@((New-Object System.Drawing.Point 300, 205), (New-Object System.Drawing.Point 420, 300), (New-Object System.Drawing.Point 470, 280), (New-Object System.Drawing.Point 600, 420), (New-Object System.Drawing.Point 720, 435)))
$g.DrawLines($crack, [System.Drawing.Point[]]@((New-Object System.Drawing.Point 420, 300), (New-Object System.Drawing.Point 380, 430)))
$g.DrawLines($crack, [System.Drawing.Point[]]@((New-Object System.Drawing.Point 600, 420), (New-Object System.Drawing.Point 650, 330), (New-Object System.Drawing.Point 735, 300)))
foreach ($b in 0..3) { $g.FillEllipse((Br (C 200 200 200)), 290 + $b * 120, 470, 50, 50) }
$g.FillEllipse((Br (C 255 40 40)), 760, 180, 18, 18)
Stamp $g "2026-12-08 11:47" $W $H
Save $bmp $g "12-problem-controller-fault.jpg"

# Battery corrosion: starter battery with crusty white-green deposits on the terminals.
$bmp, $g = New-Canvas $W $H; $g.Clear((C 60 62 66))
$g.FillRectangle((Br (C 30 30 32)), 220, 260, 560, 360); $g.FillRectangle((Br (C 45 45 48)), 220, 230, 560, 40)
$g.DrawString("12V  STARTER BATTERY", (F 'Arial' 22 $true), (Br (C 220 220 220)), 330, 420)
$g.FillRectangle((Br (C 150 150 150)), 300, 180, 60, 55); $g.FillRectangle((Br (C 150 150 150)), 640, 180, 60, 55)
for ($i = 0; $i -lt 90; $i++) {
    $col = if ($i % 3 -eq 0) { C 150 205 170 230 } else { C 235 240 230 235 }
    $g.FillEllipse((Br $col), 270 + $rnd.Next(0, 110), 150 + $rnd.Next(0, 100), $rnd.Next(10, 28), $rnd.Next(10, 22))
    $g.FillEllipse((Br $col), 615 + $rnd.Next(0, 100), 160 + $rnd.Next(0, 90), $rnd.Next(8, 22), $rnd.Next(8, 18))
}
$g.DrawLine((Pn (C 190 30 30) 16), 330, 170, 330, 40); $g.DrawLine((Pn (C 20 20 20) 16), 670, 170, 670, 40)
Stamp $g "2026-12-08 08:31" $W $H
Save $bmp $g "13-problem-battery-corrosion.jpg"

# Coolant leak: radiator with damaged fins and green coolant running out.
$bmp, $g = New-Canvas $W $H; Floor $g $W $H
$g.FillRectangle((Br (C 90 92 95)), 250, 80, 500, 470); $g.DrawRectangle((Pn (C 50 50 50) 6), 250, 80, 500, 470)
for ($i = 0; $i -lt 45; $i++) { $g.DrawLine((Pn (C 150 152 155) 3), 265, 95 + $i * 10, 735, 95 + $i * 10) }
foreach ($k in 0..5) { $g.DrawBezier((Pn (C 60 60 60) 4), 420 + $k * 12, 250, 440 + $k * 10, 280, 400 + $k * 15, 300, 430 + $k * 12, 330) }   # bent fins
$g.FillRectangle((Br (C 30 30 30)), 700, 520, 40, 70)                                         # hose
$cool = Br (C 60 200 90 200)
$g.FillRectangle($cool, 468, 320, 12, 240); $g.FillRectangle($cool, 712, 585, 12, 40)
$g.FillEllipse((Br (C 50 185 80 190)), 380, 590, 420, 100)
$g.FillEllipse((Br (C 200 255 210 70)), 470, 610, 140, 25)
Stamp $g "2026-12-08 13:20" $W $H
Save $bmp $g "14-problem-coolant-leak.jpg"

# Housing damage: dented and cracked enclosure panel with a broken door.
$bmp, $g = New-Canvas $W $H; Floor $g $W $H
Generator $g 160 150 680 420 "Propane 500kW industrial"
$g.FillEllipse((Br (C 25 55 30 230)), 470, 300, 220, 160)
$g.FillEllipse((Br (C 90 150 95 120)), 500, 320, 120, 70)
$crack = Pn (C 15 25 15) 4
$g.DrawLines($crack, [System.Drawing.Point[]]@((New-Object System.Drawing.Point 580, 380), (New-Object System.Drawing.Point 640, 450), (New-Object System.Drawing.Point 630, 520), (New-Object System.Drawing.Point 700, 565)))
$g.DrawLines($crack, [System.Drawing.Point[]]@((New-Object System.Drawing.Point 580, 380), (New-Object System.Drawing.Point 520, 470)))
foreach ($s in 0..30) { $g.FillEllipse((Br (C 150 80 40 150)), 600 + $rnd.Next(-60, 80), 430 + $rnd.Next(-40, 90), 8, 8) }    # rust
$g.FillRectangle((Br (C 50 100 58)), 840, 260, 90, 260); $g.DrawRectangle((Pn (C 20 45 25) 3), 840, 260, 90, 260)  # hanging door
Stamp $g "2026-12-08 15:05" $W $H
Save $bmp $g "15-problem-housing-damage.jpg"

# Exhaust soot: black soot around the exhaust outlet and stack.
$bmp, $g = New-Canvas $W $H; $g.Clear((C 150 175 200))
$g.FillRectangle((Br (C 120 118 112)), 0, 560, $W, 190)
Generator $g 140 260 720 330 "Diesel 200kW prime"
$g.FillRectangle((Br (C 80 80 82)), 640, 80, 70, 190)
for ($i = 0; $i -lt 140; $i++) {
    $a = $rnd.Next(60, 200)
    $g.FillEllipse((Br (C 20 20 20 $a)), 600 + $rnd.Next(-40, 140), 40 + $rnd.Next(-20, 330), $rnd.Next(14, 50), $rnd.Next(14, 50))
}
$g.FillEllipse((Br (C 60 60 60 120)), 560, -40, 260, 160)
Stamp $g "2026-12-08 16:40" $W $H
Save $bmp $g "16-problem-exhaust-soot.jpg"

# Off-topic photo for the "no match" demo: a flat tyre on a trailer.
$bmp, $g = New-Canvas $W $H; Floor $g $W $H
$g.FillRectangle((Br (C 90 90 95)), 150, 200, 700, 60)
$g.FillEllipse((Br (C 25 25 25)), 330, 250, 320, 230)
$g.FillEllipse((Br (C 160 160 165)), 420, 300, 140, 120)
$g.FillRectangle((Br (C 110 110 105)), 300, 450, 380, 60)
Stamp $g "2026-12-08 17:10" $W $H
Save $bmp $g "17-unrelated-flat-tyre.jpg"
