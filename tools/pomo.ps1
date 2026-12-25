# 25分の作業と5分の休みを数える小さな窓。休みに入ると、猫が伸びをする。
#
# 動かす: Start-Process powershell -WindowStyle Hidden -ArgumentList '-ExecutionPolicy Bypass -File tools\pomo.ps1'
# 止める: 窓の × を押す
#
# Windows に初めから入っている物だけで動く。ファイルもネットも触らない。

param(
    [double]$WorkMinutes  = 25,   # 作業の長さ（分）
    [double]$BreakMinutes = 5,    # 休みの長さ（分）
    [switch]$DrawOnly             # 絵を描く所だけ読みこむ（確かめ用。窓は出さない）
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# 猫を描く。$s は伸びの深さ（0 = ふつうに立つ、1 = いっぱいに伸びる）
function Draw-Neko($g, [double]$s) {
    $g.SmoothingMode = 'AntiAlias'
    $furColor = [System.Drawing.Color]::FromArgb(232, 160, 74)
    $fur  = New-Object System.Drawing.SolidBrush $furColor
    $dark = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(40, 40, 40))
    $darkPen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(40, 40, 40)), 1.6
    $ground  = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(211, 218, 212)), 2

    $body = New-Object System.Drawing.Pen $furColor, 26
    $leg  = New-Object System.Drawing.Pen $furColor, 7
    $tail = New-Object System.Drawing.Pen $furColor, 6
    foreach ($p in $body, $leg, $tail) { $p.StartCap = 'Round'; $p.EndCap = 'Round' }

    $floor = 84.0
    $g.DrawLine($ground, 12, [single]($floor + 3), 228, [single]($floor + 3))

    # 伸びると、お尻が上がり、胸が下がって前へ出る
    $hipX = 158.0;           $hipY = 52.0 - 14.0 * $s
    $shX  = 96.0 - 8.0 * $s; $shY  = 52.0 + 14.0 * $s

    # しっぽ
    $g.DrawBezier($tail,
        [single]($hipX + 8),  [single]($hipY - 4),
        [single]($hipX + 30), [single]($hipY - 2),
        [single]($hipX + 34), [single]($hipY - 22 - 8 * $s),
        [single]($hipX + 24), [single]($hipY - 36 - 10 * $s))

    # 後ろ足
    $g.DrawLine($leg, [single]($hipX - 4), [single]$hipY, [single]($hipX - 6), [single]$floor)
    $g.DrawLine($leg, [single]($hipX + 6), [single]$hipY, [single]($hipX + 8), [single]$floor)

    # 前足（伸びると前へ投げ出す）
    $pawX = $shX - 2.0 - 46.0 * $s
    $g.DrawLine($leg, [single]$shX, [single]$shY, [single]$pawX, [single]$floor)
    $g.DrawLine($leg, [single]($shX + 8), [single]$shY, [single]($pawX + 12), [single]$floor)

    # 胴
    $g.DrawLine($body, [single]$shX, [single]$shY, [single]$hipX, [single]$hipY)

    # 頭と耳
    $hx = $shX - 18.0; $hy = $shY - 10.0 + 6.0 * $s
    $g.FillEllipse($fur, [single]($hx - 14), [single]($hy - 13), 28, 26)
    $g.FillPolygon($fur, [System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF ([single]($hx - 12)), ([single]($hy - 6))),
        (New-Object System.Drawing.PointF ([single]($hx - 9)),  ([single]($hy - 22))),
        (New-Object System.Drawing.PointF ([single]($hx - 1)),  ([single]($hy - 10)))))
    $g.FillPolygon($fur, [System.Drawing.PointF[]]@(
        (New-Object System.Drawing.PointF ([single]($hx + 1)),  ([single]($hy - 10))),
        (New-Object System.Drawing.PointF ([single]($hx + 9)),  ([single]($hy - 22))),
        (New-Object System.Drawing.PointF ([single]($hx + 12)), ([single]($hy - 6)))))

    # 目（深く伸びている間は、気持ちよさそうに閉じる）
    if ($s -gt 0.4) {
        $g.DrawArc($darkPen, [single]($hx - 10), [single]($hy - 4), 6, 6, 200, 140)
        $g.DrawArc($darkPen, [single]($hx),      [single]($hy - 4), 6, 6, 200, 140)
    } else {
        $g.FillEllipse($dark, [single]($hx - 9), [single]($hy - 4), 4, 5)
        $g.FillEllipse($dark, [single]($hx + 1), [single]($hy - 4), 4, 5)
    }

    if ($s -gt 0.6) {
        $font = New-Object System.Drawing.Font 'Yu Gothic UI', 10
        $g.DrawString('のび〜', $font, $dark, 16, 8)
        $font.Dispose()
    }

    foreach ($o in $fur, $dark, $darkPen, $ground, $body, $leg, $tail) { $o.Dispose() }
}

if ($DrawOnly) { return }

# ---- 窓 ----
$workColor  = [System.Drawing.Color]::FromArgb(246, 247, 244)
$breakColor = [System.Drawing.Color]::FromArgb(222, 240, 228)
$fullHeight = 184
$foldHeight = 44

$form = New-Object System.Windows.Forms.Form
$form.FormBorderStyle = 'FixedToolWindow'
$form.MaximizeBox = $false
$form.TopMost = $true                       # いつも手前
$form.ClientSize = New-Object System.Drawing.Size 240, $fullHeight
$form.BackColor = $workColor
$form.StartPosition = 'Manual'
$area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$form.Location = New-Object System.Drawing.Point ($area.Right - 270), ($area.Bottom - 250)

$timeLabel = New-Object System.Windows.Forms.Label
$timeLabel.Font = New-Object System.Drawing.Font 'Yu Gothic UI', 20, ([System.Drawing.FontStyle]::Bold)
$timeLabel.Location = New-Object System.Drawing.Point 8, 2
$timeLabel.Size = New-Object System.Drawing.Size 100, 40

$phaseLabel = New-Object System.Windows.Forms.Label
$phaseLabel.Font = New-Object System.Drawing.Font 'Yu Gothic UI', 11
$phaseLabel.ForeColor = [System.Drawing.Color]::FromArgb(47, 107, 82)
$phaseLabel.Location = New-Object System.Drawing.Point 110, 12
$phaseLabel.Size = New-Object System.Drawing.Size 56, 24

$foldButton = New-Object System.Windows.Forms.Button
$foldButton.Text = '畳む'
$foldButton.Location = New-Object System.Drawing.Point 176, 8
$foldButton.Size = New-Object System.Drawing.Size 56, 28

$picture = New-Object System.Windows.Forms.PictureBox
$picture.Location = New-Object System.Drawing.Point 0, 44
$picture.Size = New-Object System.Drawing.Size 240, 96

$startButton = New-Object System.Windows.Forms.Button
$startButton.Text = 'はじめる'
$startButton.Location = New-Object System.Drawing.Point 8, 146
$startButton.Size = New-Object System.Drawing.Size 108, 30

$resetButton = New-Object System.Windows.Forms.Button
$resetButton.Text = 'やり直す'
$resetButton.Location = New-Object System.Drawing.Point 124, 146
$resetButton.Size = New-Object System.Drawing.Size 108, 30

$form.Controls.AddRange(@($timeLabel, $phaseLabel, $foldButton, $picture, $startButton, $resetButton))

# ---- 数え方 ----
$script:isBreak   = $false
$script:running   = $false
$script:remaining = $WorkMinutes * 60     # 残りの秒
$script:deadline  = Get-Date
$script:animStart = Get-Date
$script:stretch   = 0.0

function Update-View {
    $sec = [int][math]::Ceiling([math]::Max(0, $script:remaining))
    $text = '{0:00}:{1:00}' -f [math]::Floor($sec / 60), ($sec % 60)
    $name = if ($script:isBreak) { '休み' } else { '作業' }
    $timeLabel.Text  = $text
    $phaseLabel.Text = $name
    $form.Text = "$name $text"
}

# 作業か休みに入る
function Set-Phase([bool]$Break) {
    $script:isBreak = $Break
    $minutes = if ($Break) { $BreakMinutes } else { $WorkMinutes }
    $script:remaining = $minutes * 60
    $script:deadline  = (Get-Date).AddSeconds($script:remaining)
    $form.BackColor = if ($Break) { $breakColor } else { $workColor }
    if ($Break) {
        $script:animStart = Get-Date
        $animTimer.Start()
    } else {
        $animTimer.Stop()
        $script:stretch = 0.0
    }
    $picture.Invalidate()
    Update-View
}

$picture.add_Paint({ param($s, $e) Draw-Neko $e.Graphics $script:stretch })

# 時間を数える
$clock = New-Object System.Windows.Forms.Timer
$clock.Interval = 200
$clock.add_Tick({
    if ($script:running) {
        $script:remaining = ($script:deadline - (Get-Date)).TotalSeconds
        if ($script:remaining -le 0) {
            [System.Media.SystemSounds]::Asterisk.Play()
            Set-Phase (-not $script:isBreak)
        }
        Update-View
    }
})

# 休みの間、猫を伸びさせる（4秒でひと伸び）
$animTimer = New-Object System.Windows.Forms.Timer
$animTimer.Interval = 60
$animTimer.add_Tick({
    $t = ((Get-Date) - $script:animStart).TotalSeconds
    $script:stretch = (1 - [math]::Cos($t * [math]::PI / 2)) / 2
    $picture.Invalidate()
})

$startButton.add_Click({
    if ($script:running) {
        $script:running = $false
        $startButton.Text = 'はじめる'
    } else {
        $script:deadline = (Get-Date).AddSeconds($script:remaining)
        $script:running = $true
        $startButton.Text = '止める'
    }
})

$resetButton.add_Click({
    $script:running = $false
    $startButton.Text = 'はじめる'
    Set-Phase $false
})

# 畳むと、時間だけの細い窓になる
$foldButton.add_Click({
    if ($form.ClientSize.Height -gt $foldHeight) {
        $form.ClientSize = New-Object System.Drawing.Size 240, $foldHeight
        $foldButton.Text = '開く'
    } else {
        $form.ClientSize = New-Object System.Drawing.Size 240, $fullHeight
        $foldButton.Text = '畳む'
    }
})

Update-View
$clock.Start()
# 黒い窓を隠して動かすと、最初の「出す」が一度だけ無視される。それで一度出し直す
$form.Show(); $form.Hide()
[System.Windows.Forms.Application]::Run($form)
