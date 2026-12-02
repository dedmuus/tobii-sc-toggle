<p align="center">
  <img src="assets/banner.svg" alt="Tobii SC Toggle: your eye tracker turns on with Star Citizen and off when you quit" width="100%">
</p>

<p align="center">
  <a href="https://github.com/dedmuus/tobii-sc-toggle/releases/latest/download/tobii-sc-toggle.zip"><b>⬇ Download the latest version</b></a>
</p>

# Tobii SC Toggle

Your Tobii eye tracker keeps running all day, even when you're not gaming. Tobii SC Toggle runs it **only while Star Citizen is running**.

- 🎮 **Launch Star Citizen:** the tracker turns on within a few seconds.
- 🛑 **Quit the game:** the tracker turns off.
- 🪟 **Starts with Windows.** It runs quietly in the background, with no window and no tray icon.
- 🔁 **Uninstall with one click** to put Tobii back exactly how it was.

<p align="center">
  <img src="assets/how-it-works.svg" alt="Windows starts → you launch Star Citizen → tracker on → you quit → tracker off" width="100%">
</p>

## Install

1. [Download `tobii-sc-toggle.zip`](https://github.com/dedmuus/tobii-sc-toggle/releases/latest/download/tobii-sc-toggle.zip) and extract it somewhere.
2. Double-click **`Install.cmd`**.
3. Click **Yes** when Windows asks for administrator permission.

That's it. The tracker turns off right away and will come on the next time you start Star Citizen. You can delete the extracted folder afterwards, because the app copies itself to `C:\ProgramData\TobiiSCToggle`.

> **"Windows protected your PC"?** That warning appears because the script isn't signed. Click **More info → Run anyway**. Everything is plain text, so you can open the files in Notepad and check what they do before running them.

## Uninstall

Double-click **`Uninstall.cmd`** and click **Yes**. This removes the background task, sets the Tobii services back to start automatically, and starts them again.

## Requirements

- Windows 10 or 11
- A Tobii eye tracker with **Tobii Experience** installed and set up (tested with the Tobii Eye Tracker 5)
- Star Citizen

## How it works

- `Install.cmd` creates a scheduled task, `TobiiStarCitizenToggle`, that runs at Windows startup as SYSTEM, hidden.
- The task runs `TobiiSCWatcher.ps1`, which checks every 3 seconds whether `StarCitizen.exe` is running.
- When the game starts, the watcher starts every Windows service whose name begins with `Tobii`. When the game closes, it stops them again.
- The Tobii services are set to **Manual** so they don't start on their own at boot.

A log of every on/off switch is kept at `C:\ProgramData\TobiiSCToggle\watcher.log`.

## FAQ

**Tobii Experience says my tracker is disconnected.**
That's expected while the game is closed. It comes back when you launch Star Citizen.

**Can I use it with a different game?**
Yes. Open `C:\ProgramData\TobiiSCToggle\TobiiSCWatcher.ps1` in a text editor, change `$GameProcess = 'StarCitizen'` to the game's process name (without `.exe`), then restart your PC.

**A Tobii update turned my tracker back on at boot.**
Updates can set the Tobii services back to start automatically. The watcher still turns them off within a few seconds, and running `Install.cmd` again sets them back to Manual.

**Does it affect game performance?**
No. It does one quick process check every 3 seconds.

## Disclaimer

This is an unofficial fan-made tool. It is not affiliated with or endorsed by Tobii AB, Cloud Imperium Games or Roberts Space Industries. Star Citizen® is a registered trademark of Cloud Imperium Rights LLC. Use at your own risk.

## License

[MIT](LICENSE)
