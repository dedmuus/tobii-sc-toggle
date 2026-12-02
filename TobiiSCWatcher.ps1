# Turns the Tobii eye tracker on only while Star Citizen is running.
# Runs as SYSTEM via the "TobiiStarCitizenToggle" scheduled task.

$GameProcess   = 'StarCitizen'          # StarCitizen.exe
$PollSeconds   = 3
$LeftoverProcs = @('Tobii.EyeX.Engine', 'Tobii.EyeX.Interaction')
$LogFile       = Join-Path $PSScriptRoot 'watcher.log'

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
    $gameRunning  = [bool](Get-Process -Name $GameProcess -ErrorAction SilentlyContinue)
    $tobiiRunning = Test-TobiiRunning $Services
    if ($gameRunning -ne $tobiiRunning) { Set-TobiiState $gameRunning $Services }
    Start-Sleep -Seconds $PollSeconds
}
