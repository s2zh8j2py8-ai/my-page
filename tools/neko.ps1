# タスクトレイに住む小さな猫。1時間ごとに「水を飲もう」と知らせる。
# 知らせか猫を押すと、また1時間を数え直す。
#
# 動かす: Start-Process powershell -WindowStyle Hidden -ArgumentList '-ExecutionPolicy Bypass -File tools\neko.ps1'
# 止める: トレイの猫を右クリックして「おわる」
#
# Windows に初めから入っている物だけで動く。ファイルもネットも触らない。

param([int]$Minutes = 60)   # 知らせる間隔（分）

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# 猫は一匹だけ。もう住んでいたら何もしないで終わる
$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'neko-juku-my-page-neko', [ref]$created)
if (-not $created) { exit }

# 猫の顔を描いてアイコンにする（$Thirsty のときは水のしずくつき）
function New-NekoIcon([bool]$Thirsty) {
    $bmp = New-Object System.Drawing.Bitmap 32, 32
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear([System.Drawing.Color]::Transparent)

    $fur  = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(232, 160, 74))
    $dark = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(40, 40, 40))
    $pink = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(240, 130, 140))
    $blue = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(60, 150, 240))

    # 耳
    $g.FillPolygon($fur, [System.Drawing.Point[]]@(
        (New-Object System.Drawing.Point 3, 15), (New-Object System.Drawing.Point 7, 1), (New-Object System.Drawing.Point 16, 10)))
    $g.FillPolygon($fur, [System.Drawing.Point[]]@(
        (New-Object System.Drawing.Point 29, 15), (New-Object System.Drawing.Point 25, 1), (New-Object System.Drawing.Point 16, 10)))
    # 顔
    $g.FillEllipse($fur, 2, 7, 28, 23)
    # 目と鼻
    $g.FillEllipse($dark, 9, 15, 4, 6)
    $g.FillEllipse($dark, 19, 15, 4, 6)
    $g.FillPolygon($pink, [System.Drawing.Point[]]@(
        (New-Object System.Drawing.Point 14, 22), (New-Object System.Drawing.Point 18, 22), (New-Object System.Drawing.Point 16, 25)))

    if ($Thirsty) {
        # 水のしずく
        $g.FillPolygon($blue, [System.Drawing.Point[]]@(
            (New-Object System.Drawing.Point 25, 14), (New-Object System.Drawing.Point 20, 24), (New-Object System.Drawing.Point 30, 24)))
        $g.FillEllipse($blue, 19, 20, 12, 11)
    }

    $g.Dispose()
    return [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}

$iconNormal  = New-NekoIcon $false
$iconThirsty = New-NekoIcon $true

$tray = New-Object System.Windows.Forms.NotifyIcon
$tray.Icon = $iconNormal
$tray.Visible = $true

$script:thirsty  = $false
$script:deadline = (Get-Date).AddMinutes($Minutes)

# 猫にマウスをのせたときの一言
function Update-Tip {
    if ($script:thirsty) {
        $tray.Text = '水を飲もう（押すと数え直し）'
    } else {
        $left = [int][math]::Ceiling(($script:deadline - (Get-Date)).TotalMinutes)
        $tray.Text = "猫の先生：次の水まで あと $left 分"
    }
}

# 押されたら、また初めから数え直す
function Reset-Count {
    $script:thirsty  = $false
    $script:deadline = (Get-Date).AddMinutes($Minutes)
    $tray.Icon = $iconNormal
    Update-Tip
}

function Stop-Neko {
    $timer.Stop()
    $tray.Visible = $false
    $tray.Dispose()
    [System.Windows.Forms.Application]::Exit()
}

# 知らせを押す、または猫を左クリックで数え直し
$tray.add_BalloonTipClicked({ Reset-Count })
$tray.add_MouseClick({ param($s, $e) if ($e.Button -eq 'Left') { Reset-Count } })

# 右クリックの品書き
$menu = New-Object System.Windows.Forms.ContextMenuStrip
[void]$menu.Items.Add('水を飲んだ（数え直す）', $null, { Reset-Count })
[void]$menu.Items.Add('おわる', $null, { Stop-Neko })
$tray.ContextMenuStrip = $menu

# 1秒ごとに時計を見る
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 1000
$timer.add_Tick({
    if ((Get-Date) -ge $script:deadline) {
        $script:thirsty = $true
        $tray.Icon = $iconThirsty
        $tray.ShowBalloonTip(10000, '猫の先生', '水を飲もう。飲んだら、ここか猫を押してね。', 'None')
        # 押されるまでは、10分おきにもう一度知らせる
        $script:deadline = (Get-Date).AddMinutes(10)
    }
    Update-Tip
})

Update-Tip
$timer.Start()
[System.Windows.Forms.Application]::Run()

$mutex.ReleaseMutex()
