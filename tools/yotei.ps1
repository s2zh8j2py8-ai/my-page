# 画面の隅に小さな猫を置いて、次の予定の名前と、始まるまでの時間を出す。
# 予定は Windows のカレンダーから読む（読むだけ）。読めない時は、この場所の yotei.txt を読む。
#
# 動かす: Start-Process powershell -WindowStyle Hidden -ArgumentList '-ExecutionPolicy Bypass -File tools\yotei.ps1'
# 止める: 窓の × を押す
#
# Windows に初めから入っている物だけで動く。何も書きこまない。ネットにも送らない。

param(
    [string]$File = (Join-Path (Split-Path $PSScriptRoot -Parent) 'yotei.txt'),  # カレンダーが読めない時に読む所
    [switch]$UseFile,   # カレンダーを読まず、いつも yotei.txt を読む
    [switch]$Once       # 窓を出さず、次の予定を一度だけ書き出して終わる（確かめ用）
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.Runtime.WindowsRuntime

# ---- 予定を読む ----

$asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]

# Windows の「あとで返事が来る」呼び出しを、返事が来るまで待つ
function Wait-Op($op, $type) {
    $task = $asTask.MakeGenericMethod($type).Invoke($null, @($op))
    if (-not $task.Wait(15000)) { throw 'カレンダーの返事が来ない' }
    $task.Result
}

# Windows のカレンダーから、これから7日の予定を読む。読めなければ失敗（throw）する
function Get-FromCalendar {
    $null = [Windows.ApplicationModel.Appointments.AppointmentManager, Windows.ApplicationModel.Appointments, ContentType = WindowsRuntime]
    $store = Wait-Op ([Windows.ApplicationModel.Appointments.AppointmentManager]::RequestStoreAsync(
        [Windows.ApplicationModel.Appointments.AppointmentStoreAccessType]::AllCalendarsReadOnly)) `
        ([Windows.ApplicationModel.Appointments.AppointmentStore])
    if ($null -eq $store) { throw 'カレンダーを開けない' }
    $list = Wait-Op ($store.FindAppointmentsAsync([DateTimeOffset]::Now, [TimeSpan]::FromDays(7))) `
        ([System.Collections.Generic.IReadOnlyList[Windows.ApplicationModel.Appointments.Appointment]])
    foreach ($a in $list) {
        if (-not $a.AllDay) {   # 一日じゅうの予定は「何分前」が無いので外す
            [pscustomobject]@{ Name = $a.Subject; Start = $a.StartTime.LocalDateTime }
        }
    }
}

# yotei.txt から予定を読む。書き方は yotei.txt の初めを見る
function Get-FromFile($path) {
    if (-not (Test-Path -LiteralPath $path)) { return }
    $now = Get-Date
    foreach ($line in Get-Content -LiteralPath $path -Encoding UTF8) {
        $line = $line.Trim()
        if ($line -eq '' -or $line.StartsWith('#')) { continue }
        try {
            if ($line -match '^(\d{4})[-/](\d{1,2})[-/](\d{1,2})\s+(\d{1,2}):(\d{2})\s+(.+)$') {
                $start = Get-Date -Year $Matches[1] -Month $Matches[2] -Day $Matches[3] -Hour $Matches[4] -Minute $Matches[5] -Second 0 -Millisecond 0
                [pscustomobject]@{ Name = $Matches[6]; Start = $start }
            } elseif ($line -match '^(\d{1,2}):(\d{2})\s+(.+)$') {
                # 日付なしは毎日。今日の分が過ぎていたら明日
                $start = Get-Date -Hour $Matches[1] -Minute $Matches[2] -Second 0 -Millisecond 0
                if ($start -le $now) { $start = $start.AddDays(1) }
                [pscustomobject]@{ Name = $Matches[3]; Start = $start }
            }
        } catch { }   # ありえない日付や時刻の行は読み飛ばす
    }
}

# 次の予定を一つ選ぶ。Source はどこから読んだか
function Get-NextEvent {
    $source = 'カレンダー'
    $events = $null
    if ($UseFile) {
        $source = 'yotei.txt'
        $events = @(Get-FromFile $File)
    } else {
        try { $events = @(Get-FromCalendar) }
        catch {
            $source = 'yotei.txt'
            $events = @(Get-FromFile $File)
        }
    }
    $now = Get-Date
    $next = $events | Where-Object { $_.Start -gt $now } | Sort-Object Start | Select-Object -First 1
    [pscustomobject]@{ Source = $source; Event = $next }
}

# 始まるまでの時間を言葉にする
function Format-Left($start) {
    $m = [int][math]::Ceiling(($start - (Get-Date)).TotalMinutes)
    if ($m -lt 60)   { return "あと $m 分" }
    if ($m -lt 1440) { return "あと $([math]::Floor($m / 60)) 時間 $($m % 60) 分" }
    return "あと $([math]::Floor($m / 1440)) 日（$($start.ToString('M/d H:mm'))）"
}

if ($Once) {
    $r = Get-NextEvent
    $r.Source
    if ($r.Event) { $r.Event.Name; Format-Left $r.Event.Start } else { '予定はありません' }
    return
}

# ---- 窓 ----

# 猫の顔を描く
function Draw-Face($g) {
    $g.SmoothingMode = 'AntiAlias'
    $fur  = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(232, 160, 74))
    $dark = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(40, 40, 40))
    $pink = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(240, 130, 140))
    $g.FillPolygon($fur, [System.Drawing.Point[]]@(
        (New-Object System.Drawing.Point 6, 24), (New-Object System.Drawing.Point 12, 4), (New-Object System.Drawing.Point 26, 16)))
    $g.FillPolygon($fur, [System.Drawing.Point[]]@(
        (New-Object System.Drawing.Point 46, 24), (New-Object System.Drawing.Point 40, 4), (New-Object System.Drawing.Point 26, 16)))
    $g.FillEllipse($fur, 4, 12, 44, 36)
    $g.FillEllipse($dark, 15, 25, 6, 9)
    $g.FillEllipse($dark, 31, 25, 6, 9)
    $g.FillPolygon($pink, [System.Drawing.Point[]]@(
        (New-Object System.Drawing.Point 23, 36), (New-Object System.Drawing.Point 29, 36), (New-Object System.Drawing.Point 26, 40)))
    foreach ($o in $fur, $dark, $pink) { $o.Dispose() }
}

$calm = [System.Drawing.Color]::FromArgb(38, 51, 45)
$soon = [System.Drawing.Color]::FromArgb(192, 57, 43)

$form = New-Object System.Windows.Forms.Form
$form.Text = '次の予定'
$form.FormBorderStyle = 'FixedToolWindow'
$form.TopMost = $true
$form.ClientSize = New-Object System.Drawing.Size 270, 62
$form.BackColor = [System.Drawing.Color]::FromArgb(246, 247, 244)
$form.StartPosition = 'Manual'
$area = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$form.Location = New-Object System.Drawing.Point ($area.Right - 300), ($area.Top + 20)   # 右上の隅

$picture = New-Object System.Windows.Forms.PictureBox
$picture.Location = New-Object System.Drawing.Point 4, 5
$picture.Size = New-Object System.Drawing.Size 52, 52
$picture.add_Paint({ param($s, $e) Draw-Face $e.Graphics })

$nameLabel = New-Object System.Windows.Forms.Label
$nameLabel.Font = New-Object System.Drawing.Font 'Yu Gothic UI', 11, ([System.Drawing.FontStyle]::Bold)
$nameLabel.ForeColor = $calm
$nameLabel.AutoEllipsis = $true
$nameLabel.Location = New-Object System.Drawing.Point 60, 6
$nameLabel.Size = New-Object System.Drawing.Size 204, 24

$leftLabel = New-Object System.Windows.Forms.Label
$leftLabel.Font = New-Object System.Drawing.Font 'Yu Gothic UI', 10
$leftLabel.ForeColor = $calm
$leftLabel.Location = New-Object System.Drawing.Point 60, 32
$leftLabel.Size = New-Object System.Drawing.Size 130, 22

$sourceLabel = New-Object System.Windows.Forms.Label
$sourceLabel.Font = New-Object System.Drawing.Font 'Yu Gothic UI', 8
$sourceLabel.ForeColor = [System.Drawing.Color]::FromArgb(130, 140, 134)
$sourceLabel.TextAlign = 'MiddleRight'
$sourceLabel.Location = New-Object System.Drawing.Point 190, 34
$sourceLabel.Size = New-Object System.Drawing.Size 76, 20

$tip = New-Object System.Windows.Forms.ToolTip
$form.Controls.AddRange(@($picture, $nameLabel, $leftLabel, $sourceLabel))

$script:next   = $null
$script:readAt = [datetime]::MinValue

# 予定を読み直す
function Read-Events {
    $script:next   = Get-NextEvent
    $script:readAt = Get-Date
}

function Update-View {
    $sourceLabel.Text = $script:next.Source
    $e = $script:next.Event
    if ($e) {
        $nameLabel.Text = $e.Name
        $leftLabel.Text = Format-Left $e.Start
        $near = (($e.Start - (Get-Date)).TotalMinutes -le 10)   # 10分前からは赤くする
        $leftLabel.ForeColor = if ($near) { $soon } else { $calm }
        $tip.SetToolTip($nameLabel, "$($e.Name)（$($e.Start.ToString('M/d H:mm')) から）")
    } else {
        $nameLabel.Text = '予定はありません'
        $leftLabel.Text = 'のんびりしよう'
        $leftLabel.ForeColor = $calm
        $tip.SetToolTip($nameLabel, '')
    }
}

# 15秒ごとに時間を書き直す。5分ごと、または予定が始まったら、読み直す
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 15000
$timer.add_Tick({
    $now = Get-Date
    $started = ($script:next.Event -and $script:next.Event.Start -le $now)
    if ($started -or ($now - $script:readAt).TotalMinutes -ge 5) { Read-Events }
    Update-View
})

Read-Events
Update-View
$timer.Start()
# 黒い窓を隠して動かすと、最初の「出す」が一度だけ無視される。それで一度出し直す
$form.Show(); $form.Hide()
[System.Windows.Forms.Application]::Run($form)
