# Run as administrator. Installs the watcher and registers it to start with Windows.
param([switch]$Uninstall)

$ErrorActionPreference = 'Stop'
$TaskName   = 'TobiiStarCitizenToggle'
$InstallDir = 'C:\ProgramData\TobiiSCToggle'
$Services   = @(Get-Service -ErrorAction SilentlyContinue | Where-Object { $_.Name -like 'Tobii*' } | ForEach-Object Name)

if (-not $Services -and -not $Uninstall) {
    throw 'No Tobii services found. Install Tobii Experience and set up your eye tracker first.'
}

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Run this script as administrator.'
}

if ($Uninstall) {
    Stop-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false -ErrorAction SilentlyContinue
    foreach ($s in $Services) {
        Set-Service -Name $s -StartupType Automatic
        Start-Service -Name $s -ErrorAction SilentlyContinue
    }
    Remove-Item $InstallDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host 'Uninstalled. Tobii services restored to Automatic and started.'
    return
}

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'TobiiSCWatcher.ps1') $InstallDir -Force

# Stop Windows from starting Tobii at boot; the watcher starts it when needed.
foreach ($s in $Services) { Set-Service -Name $s -StartupType Manual }

$action    = New-ScheduledTaskAction -Execute 'powershell.exe' `
               -Argument "-NoProfile -NonInteractive -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$InstallDir\TobiiSCWatcher.ps1`""
$trigger   = New-ScheduledTaskTrigger -AtStartup
$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
               -ExecutionTimeLimit ([TimeSpan]::Zero) -RestartCount 999 -RestartInterval (New-TimeSpan -Minutes 1) `
               -MultipleInstances IgnoreNew

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal `
    -Settings $settings -Description 'Runs the Tobii eye tracker only while Star Citizen is running.' -Force | Out-Null
Start-ScheduledTask -TaskName $TaskName

Write-Host "Installed to $InstallDir and started."
Write-Host "Tobii services managed: $($Services -join ', ')"
Write-Host "Log: $InstallDir\watcher.log"
