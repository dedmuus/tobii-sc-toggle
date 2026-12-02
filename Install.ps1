# Run as administrator. Installs the watcher and registers it to start with Windows.
param([switch]$Uninstall)

$ErrorActionPreference = 'Stop'
$TaskName   = 'TobiiStarCitizenToggle'
$InstallDir = 'C:\ProgramData\TobiiSCToggle'
$ShortcutPath = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\Tobii Game Toggle.lnk'
$TrayShortcut = Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs\StartUp\Tobii Game Toggle Tray.lnk'

function Stop-AppWindows([string[]]$scripts) {
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" |
        Where-Object { $cl = $_.CommandLine; $scripts | Where-Object { $cl -like "*$_*" } } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}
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
    Stop-AppWindows 'TobiiTray.ps1', 'TobiiGameToggle.ps1'
    Remove-Item $ShortcutPath, $TrayShortcut -Force -ErrorAction SilentlyContinue
    Remove-Item $InstallDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host 'Uninstalled. Tobii services restored to Automatic and started.'
    return
}

Stop-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue   # so a reinstall runs the new watcher
Stop-AppWindows 'TobiiTray.ps1', 'TobiiGameToggle.ps1'                    # and the new tray icon and window

New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
foreach ($f in 'TobiiSCWatcher.ps1', 'TobiiGameToggle.ps1', 'TobiiTray.ps1', 'TobiiGameToggle.ico', 'VERSION') {
    Copy-Item (Join-Path $PSScriptRoot $f) $InstallDir -Force
}

# Game list: keep an existing one on reinstall. Normal users may edit this file (and only this file)
# so the Tobii Game Toggle window works without admin rights. It is read as data, never run.
$GamesFile = Join-Path $InstallDir 'games.json'
if (-not (Test-Path $GamesFile)) {
    '{ "games": [ { "name": "Star Citizen", "process": "StarCitizen" } ] }' | Set-Content $GamesFile -Encoding UTF8
}
icacls $GamesFile /grant '*S-1-5-32-545:(M)' | Out-Null   # BUILTIN\Users: modify

# Start menu shortcut for the game manager window, and a Startup shortcut for the tray icon (every user, at sign-in).
# WindowStyle 7 starts the PowerShell console minimized so it doesn't flash before it hides.
$shell = New-Object -ComObject WScript.Shell
foreach ($s in @(@($ShortcutPath, 'TobiiGameToggle.ps1', 'Choose which games turn your Tobii eye tracker on'),
                 @($TrayShortcut, 'TobiiTray.ps1', 'Shows whether your Tobii eye tracker is on'))) {
    $lnk = $shell.CreateShortcut($s[0])
    $lnk.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
    $lnk.Arguments = "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$InstallDir\$($s[1])`""
    $lnk.IconLocation = "$InstallDir\TobiiGameToggle.ico,0"
    $lnk.Description = $s[2]
    $lnk.WorkingDirectory = $InstallDir
    $lnk.WindowStyle = 7
    $lnk.Save()
}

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
    -Settings $settings -Description 'Runs the Tobii eye tracker only while one of your games is running.' -Force | Out-Null
Start-ScheduledTask -TaskName $TaskName

Write-Host "Installed to $InstallDir and started."
Write-Host "Tobii services managed: $($Services -join ', ')"
Write-Host "Log: $InstallDir\watcher.log"
Write-Host "Open 'Tobii Game Toggle' from the Start menu to add more games."
