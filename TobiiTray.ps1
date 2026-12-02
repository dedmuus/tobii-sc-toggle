# System tray icon for Tobii Game Toggle. Runs per user at logon and shows whether the tracker is on.
# The background watcher runs as SYSTEM and can't show anything, so this reads the status.json it writes.
param([string]$DataDir = 'C:\ProgramData\TobiiSCToggle')

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$ProgressPreference = 'SilentlyContinue'   # progress bars make downloads very slow in PowerShell 5.1

$created = $false
$mutex = [Threading.Mutex]::new($true, 'Local\TobiiGameToggleTray', [ref]$created)
if (-not $created) { return }   # already running for this user

$StatusFile = Join-Path $DataDir 'status.json'
$Shortcut   = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Tobii Game Toggle.lnk'
$size       = [Windows.Forms.SystemInformation]::SmallIconSize
$iconBytes  = [IO.File]::ReadAllBytes((Join-Path $DataDir 'TobiiGameToggle.ico'))   # read into memory: no file lock
$baseIcon   = [Drawing.Icon]::new([IO.MemoryStream]::new($iconBytes), $size)

function New-StateIcon([bool]$gray, [string]$dot) {
    $src = $baseIcon.ToBitmap()
    $bmp = [Drawing.Bitmap]::new($src.Width, $src.Height)
    $g = [Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $attr = [Drawing.Imaging.ImageAttributes]::new()
    if ($gray) {
        $m = [Drawing.Imaging.ColorMatrix]::new()
        foreach ($row in 0..2) { $m[$row, 0] = 0.3; $m[$row, 1] = 0.3; $m[$row, 2] = 0.3 }
        $m[3, 3] = 0.8
        $attr.SetColorMatrix($m)
    }
    $g.DrawImage($src, [Drawing.Rectangle]::new(0, 0, $bmp.Width, $bmp.Height), 0, 0, $src.Width, $src.Height, 'Pixel', $attr)
    if ($dot) {
        $d = [int]($bmp.Width * 0.45)
        $g.FillEllipse([Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml($dot)), $bmp.Width - $d, $bmp.Height - $d, $d - 1, $d - 1)
    }
    $g.Dispose(); $src.Dispose()
    [Drawing.Icon]::FromHandle($bmp.GetHicon())
}

$icons = @{
    on      = New-StateIcon $false '#3EE07A'
    off     = New-StateIcon $true  $null
    stopped = New-StateIcon $true  '#FFB547'
}

function Open-Window { Start-Process explorer.exe "`"$Shortcut`"" }

$menu = [Windows.Forms.ContextMenuStrip]::new()
$statusItem = $menu.Items.Add('Checking...')
$statusItem.Enabled = $false
[void]$menu.Items.Add('-')
$openItem = $menu.Items.Add('Open Tobii Game Toggle')
$openItem.Font = [Drawing.Font]::new($openItem.Font, [Drawing.FontStyle]::Bold)
$openItem.Add_Click({ Open-Window })
$updateItem = $menu.Items.Add('Install update')
$updateItem.Visible = $false
$updateItem.Add_Click({ Install-Update })
$quitItem = $menu.Items.Add('Hide tray icon until next sign-in')
$quitItem.Add_Click({ $tray.Visible = $false; [Windows.Forms.Application]::Exit() })

$tray = [Windows.Forms.NotifyIcon]::new()
$tray.ContextMenuStrip = $menu
$tray.Add_MouseClick({ if ($_.Button -eq 'Left') { Open-Window } })

function Update-Tray {
    $st = $null
    try { $st = Get-Content $StatusFile -Raw -ErrorAction Stop | ConvertFrom-Json } catch {}
    $fresh = $st -and ((Get-Date) - [datetime]$st.time).TotalSeconds -lt 20
    if (-not $fresh) {
        $tray.Icon = $icons.stopped; $text = 'Background watcher not running'
    } elseif ($st.trackerOn) {
        $tray.Icon = $icons.on; $text = "Eye tracker ON: $($st.game)"
    } else {
        $tray.Icon = $icons.off; $text = 'Eye tracker OFF'
    }
    $statusItem.Text = $text
    $tip = "Tobii Game Toggle`n$text"
    $tray.Text = $tip.Substring(0, [Math]::Min(63, $tip.Length))   # tooltip limit
}

# --- Updates: check GitHub's latest release; install only when the user clicks ---
$Repo = 'dedmuus/tobii-sc-toggle'
$installed = [version]'0.0'
try { $installed = [version](Get-Content (Join-Path $DataDir 'VERSION') -Raw).Trim() } catch {}
$script:release = $null
$script:notified = $false

function Test-Update {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $r = Invoke-RestMethod "https://api.github.com/repos/$Repo/releases/latest" -TimeoutSec 10 `
                 -Headers @{ 'User-Agent' = 'TobiiGameToggle' }
        $latest = [version]($r.tag_name -replace '^v', '')
        $asset = $r.assets | Where-Object name -eq 'tobii-sc-toggle.zip' | Select-Object -First 1
        if ($latest -gt $installed -and $asset) {
            $script:release = @{ version = $latest; asset = $asset }
            $updateItem.Text = "Install update v$latest"
            $updateItem.Visible = $true
            if (-not $script:notified) {
                $tray.ShowBalloonTip(8000, 'Tobii Game Toggle update', "Version $latest is available. Right-click the tray icon to install it.", 'Info')
                $script:notified = $true
            }
        }
    } catch {}   # offline or rate-limited: try again next time
}

function Install-Update {
    $rel = $script:release
    if (-not $rel) { return }
    try {
        $dir = Join-Path $env:TEMP "TobiiGameToggleUpdate\$($rel.version)"
        Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue
        New-Item -ItemType Directory -Force $dir | Out-Null
        $zip = Join-Path $dir 'tobii-sc-toggle.zip'
        Invoke-WebRequest $rel.asset.browser_download_url -OutFile $zip -UseBasicParsing -TimeoutSec 120 `
            -Headers @{ 'User-Agent' = 'TobiiGameToggle' }
        if ($rel.asset.digest -match '^sha256:([0-9a-f]{64})$') {
            if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne $Matches[1]) { throw 'The download is damaged (checksum mismatch).' }
        }
        Expand-Archive $zip (Join-Path $dir 'files') -Force
        $cmd = Get-ChildItem (Join-Path $dir 'files') -Recurse -Filter Install.cmd | Select-Object -First 1
        if (-not $cmd) { throw 'Install.cmd not found in the download.' }
        Start-Process $cmd.FullName -WorkingDirectory $cmd.DirectoryName   # asks for admin, then replaces this tray icon
    } catch {
        $tray.ShowBalloonTip(8000, 'Update failed', "$($_.Exception.Message) You can download it from github.com/$Repo.", 'Error')
    }
}

Update-Tray
$tray.Visible = $true

$timer = [Windows.Forms.Timer]::new()
$timer.Interval = 2000
$timer.Add_Tick({ Update-Tray })
$timer.Start()

$updateTimer = [Windows.Forms.Timer]::new()
$updateTimer.Interval = 30000   # first check 30 s after sign-in, then every 6 hours
$updateTimer.Add_Tick({ $updateTimer.Interval = 6 * 3600 * 1000; Test-Update })
$updateTimer.Start()

[Windows.Forms.Application]::Run()
$tray.Dispose()
$mutex.ReleaseMutex()
