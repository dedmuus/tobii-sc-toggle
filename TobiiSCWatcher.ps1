# Turns the Tobii eye tracker on only while one of your games is running.
# Runs as SYSTEM via the "TobiiStarCitizenToggle" scheduled task.
# The game list lives in games.json and is edited with the Tobii Game Toggle window.

$PollSeconds   = 3
$LeftoverProcs = @('Tobii.EyeX.Engine', 'Tobii.EyeX.Interaction')
$LogFile       = Join-Path $PSScriptRoot 'watcher.log'
$GamesFile     = Join-Path $PSScriptRoot 'games.json'
$StatusFile    = Join-Path $PSScriptRoot 'status.json'
$DefaultGames  = @([pscustomobject]@{ name = 'Star Citizen'; process = 'StarCitizen' })

# Reads games.json. Process names are only used as data, never run.
function Get-Games {
    try {
        $data = Get-Content $GamesFile -Raw -ErrorAction Stop | ConvertFrom-Json
        $list = @($data.games | Where-Object { $_.process -match '^[\w.\- ]+$' })
        return $list
    } catch {
        return $DefaultGames
    }
}

function Write-Status([bool]$on, [string]$game) {
    try {
        [pscustomobject]@{ time = (Get-Date).ToString('o'); trackerOn = $on; game = $game } |
            ConvertTo-Json -Compress | Set-Content -Path $StatusFile -Encoding UTF8
    } catch {}
}

# Finds the Tobii services on this PC, in start order:
# device runtime first, "Tobii Service" last. Stop order is the reverse.
function Get-TobiiServices {
    Get-Service -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like 'Tobii*' } |
        Sort-Object @{ Expression = { if ($_.Name -eq 'Tobii Service') { 2 } elseif ($_.Name -like 'TobiiIS*') { 0 } else { 1 } } }, Name |
        ForEach-Object Name
}

function Write-Log($msg) {
    try {
        if ((Test-Path $LogFile) -and (Get-Item $LogFile).Length -gt 512KB) {
            Move-Item $LogFile "$LogFile.old" -Force
        }
        Add-Content -Path $LogFile -Value "$(Get-Date -Format s)  $msg"
    } catch {}
}

function Set-TobiiState([bool]$on, [string[]]$services) {
    if ($on) {
        foreach ($s in $services) {
            try { Start-Service -Name $s -ErrorAction Stop } catch { Write-Log "start $s failed: $_" }
        }
        Write-Log 'Tobii ON'
    } else {
        $rev = @($services); [array]::Reverse($rev)
        foreach ($s in $rev) {
            try { Stop-Service -Name $s -Force -ErrorAction Stop } catch { Write-Log "stop $s failed: $_" }
        }
        Get-Process -Name $LeftoverProcs -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Write-Log 'Tobii OFF'
    }
}

function Test-TobiiRunning([string[]]$services) {
    foreach ($s in $services) {
        $svc = Get-Service -Name $s -ErrorAction SilentlyContinue
        if ($svc -and $svc.Status -ne 'Stopped') { return $true }
    }
    return $false
}

$Services = @(Get-TobiiServices)
Write-Log "Watcher started. Services: $($Services -join ', ')"
if (-not $Services) { Write-Log 'No Tobii services found.' }

while ($true) {
    $games   = Get-Games
    $running = $null
    foreach ($g in $games) {
        if (Get-Process -Name ($g.process -replace '\.exe$', '') -ErrorAction SilentlyContinue) { $running = $g; break }
    }
    $gameRunning  = [bool]$running
    $tobiiRunning = Test-TobiiRunning $Services
    if ($gameRunning -ne $tobiiRunning) {
        if ($running) { Write-Log "Game detected: $($running.name)" }
        Set-TobiiState $gameRunning $Services
    }
    Write-Status $gameRunning ($(if ($running) { $running.name } else { '' }))
    Start-Sleep -Seconds $PollSeconds
}
