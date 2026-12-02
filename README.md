<p align="center">
  <img src="assets/banner.svg" alt="Tobii SC Toggle: your eye tracker turns on with Star Citizen and off when you quit" width="100%">
</p>

<p align="center">
  <a href="https://github.com/dedmuus/tobii-sc-toggle/releases/latest/download/tobii-sc-toggle.zip"><b>⬇ Download the latest version</b></a>
</p>

# Tobii SC Toggle

Your Tobii eye tracker keeps running all day, even when you're not gaming. Tobii SC Toggle runs it **only while Star Citizen, or any other game you pick, is running**.

- 🎮 **Launch your game:** the tracker turns on within a few seconds.
- 🛑 **Quit the game:** the tracker turns off.
- ➕ **Add any game** from a simple window: browse to its `.exe` or pick it while it's running.
- 🪟 **Starts with Windows** and runs quietly in the background.
- 👁 **Tray icon** shows at a glance whether the tracker is on.
- ⬆ **Updates itself:** you get a notification when a new version is out, and one click installs it.
- 🔁 **Uninstall with one click** to put Tobii back exactly how it was.

<p align="center">
  <img src="assets/how-it-works.svg" alt="Windows starts → you launch Star Citizen → tracker on → you quit → tracker off" width="100%">
</p>

## Install

1. [Download `tobii-sc-toggle.zip`](https://github.com/dedmuus/tobii-sc-toggle/releases/latest/download/tobii-sc-toggle.zip) and extract it somewhere.
2. Double-click **`Install.cmd`**.
3. Click **Yes** when Windows asks for administrator permission.

That's it. The tracker turns off right away and will come on the next time you start Star Citizen. The **Tobii Game Toggle** window opens so you can add more games, and the eye icon appears in your system tray. You can delete the extracted folder afterwards, because the app copies itself to `C:\ProgramData\TobiiSCToggle`.

## Add more games

Open **Tobii Game Toggle** from the Start menu.

<p align="center">
  <img src="assets/app-screenshot.png" alt="Tobii Game Toggle window showing tracker status, a list of games and an Add a game panel" width="480">
</p>

- **Browse for game .exe…**: pick the game's program file. The name fills in for you.
- **Pick a running app**: start the game first, then choose it from the list.
- Click **Add game**. The tracker turns on the next time that game runs, with no restart needed.
- Click **Remove** to take a game off the list.

The top of the window shows whether the tracker is on right now and which game turned it on.

> **"Windows protected your PC"?** That warning appears because the script isn't signed. Click **More info → Run anyway**. Everything is plain text, so you can open the files in Notepad and check what they do before running them.

## Tray icon

The eye icon in the system tray (near the clock) shows the tracker's state:

<p align="center">
  <img src="assets/tray-icons.png" alt="Tray icon states: color with a green dot when the tracker is on, grey when off, grey with an orange dot when the watcher is stopped" width="640">
</p>

- **Click** it to open the Tobii Game Toggle window.
- **Hover** over it to see which game turned the tracker on.
- **Right-click** it for the menu: open the window, install an update, or hide the icon until you next sign in.

If you don't see it, click the **^** arrow next to the clock and drag the eye onto the taskbar.

## Updates

You don't need to come back here for new versions. The tray icon checks this page for a new release when you sign in and every 6 hours after that. When there's one, you get a notification. Right-click the tray icon, choose **Install update**, and click **Yes** when Windows asks for permission. Your game list is kept.

Updates never install without your click. Each download is checked against the SHA-256 checksum GitHub publishes for it. If you installed version 1.1.0 or older, download this version once by hand; after that, updates come through the tray icon.

## Uninstall

Double-click **`Uninstall.cmd`** and click **Yes**. This removes the background task and tray icon, sets the Tobii services back to start automatically, and starts them again.

## Requirements

- Windows 10 or 11
- A Tobii eye tracker with **Tobii Experience** installed and set up (tested with the Tobii Eye Tracker 5)
- Star Citizen

## How it works

- `Install.cmd` creates a scheduled task, `TobiiStarCitizenToggle`, that runs at Windows startup as SYSTEM, hidden.
- The task runs `TobiiSCWatcher.ps1`, which checks every 3 seconds whether any game in `games.json` is running. Star Citizen (`StarCitizen.exe`) is on the list by default.
- The tray icon runs as you when you sign in (from the Startup folder). It reads the watcher's status file and checks GitHub for updates.
- The Tobii Game Toggle window edits `games.json`. Normal users can edit that one file, so the window doesn't need admin rights. Game names are only read as text and never run.
- When the game starts, the watcher starts every Windows service whose name begins with `Tobii`. When the game closes, it stops them again.
- The Tobii services are set to **Manual** so they don't start on their own at boot.

A log of every on/off switch is kept at `C:\ProgramData\TobiiSCToggle\watcher.log`.

## FAQ

**Tobii Experience says my tracker is disconnected.**
That's expected while the game is closed. It comes back when you launch Star Citizen.

**Can I use it with other games?**
Yes. Add them in the Tobii Game Toggle window (see [Add more games](#add-more-games)).

**The window says "Background watcher not running".**
Run `Install.cmd` again, or restart your PC. The tray icon shows an orange dot while this is the case.

**A Tobii update turned my tracker back on at boot.**
Updates can set the Tobii services back to start automatically. The watcher still turns them off within a few seconds, and running `Install.cmd` again sets them back to Manual.

**Does it affect game performance?**
No. It does one quick process check every 3 seconds.

## Disclaimer

This is an unofficial fan-made tool. It is not affiliated with or endorsed by Tobii AB, Cloud Imperium Games or Roberts Space Industries. Star Citizen® is a registered trademark of Cloud Imperium Rights LLC. Use at your own risk.

## License

[MIT](LICENSE)
