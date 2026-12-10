# Deploying Claude Account Switcher (for IT and firms)

The switcher installs per user, with no admin rights, using a standard [Inno Setup](https://jrsoftware.org/isinfo.php) installer. This page is for IT teams and MSPs rolling it out to more than one PC.

> **Tested so far:** interactive installs on Windows 11. Silent install follows Inno Setup's standard switches but hasn't yet been tested through Intune or another RMM. If you deploy it that way, please [open an issue](https://github.com/blackrowan-studio/claude-account-switcher/issues/new/choose) with how it went.

## When it fits

The switcher is for people who use **more than one Claude account on one Windows login**, typically a company account and a personal one. It keeps each account's sign-in, connectors and local sessions separate, so company work stays on the company account. If your policy is that staff use only their company account on company PCs, you don't need it.

## Requirements

- Windows 10 or 11
- The [Claude desktop app](https://claude.ai/download), installed for the same user and **signed in to one account before the switcher is installed**. Setup names that account and saves it as the first one.
- Windows PowerShell 5.1 (built into Windows)
- Internet access to `github.com` / `api.github.com` for update checks (optional)

## Silent install

Download `ClaudeSwitcher-Setup-<version>.exe` from the [Releases page](https://github.com/blackrowan-studio/claude-account-switcher/releases/latest) and run it **in the user's context** (not as SYSTEM), after Claude is installed and signed in:

```
ClaudeSwitcher-Setup-1.4.1.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG="%TEMP%\ClaudeSwitcher-setup.log"
```

| Switch | What it does |
|---|---|
| `/VERYSILENT` | No wizard and no progress window |
| `/SUPPRESSMSGBOXES` | Answers setup's own message boxes with their defaults |
| `/NORESTART` | Never restarts Windows (the switcher doesn't need a restart) |
| `/LOG="path"` | Writes Inno Setup's install log to that file |

What happens:

- On a first install, the account Claude is signed in to is named **Work** and a second account named **Personal** is added. Users can add more accounts from the tray menu. Choosing the names on the command line is planned for a later version.
- On a PC that already has the switcher, it upgrades and keeps the user's accounts and settings.
- The tray icon starts when setup finishes, and at every Windows sign-in.
- If Claude isn't installed or signed in, setup can't finish setting up. The switcher then shows its own message saying why; `/SUPPRESSMSGBOXES` doesn't hide that one. Install and sign in to Claude first.

**SmartScreen:** the installer isn't code-signed, so Windows SmartScreen warns when a user runs it by hand. Silent deployment through your RMM normally isn't affected. To allow it in Defender or WDAC, use the file's SHA-256, shown next to each file on the Releases page.

## Intune (Win32 app)

| Setting | Value |
|---|---|
| Install command | `ClaudeSwitcher-Setup-1.4.1.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART` |
| Uninstall command | `"%LOCALAPPDATA%\ClaudeSwitcher\unins000.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART` |
| Install behavior | **User** |
| Dependency | The Claude desktop app, installed and signed in first |
| Detection rule | File exists: `%LOCALAPPDATA%\ClaudeSwitcher\ClaudeSwitcher.ps1` |

Package the installer with the Microsoft Win32 Content Prep Tool as usual. Not in WinGet yet.

## Turning off update checks

The switcher checks GitHub once a day for a newer release and asks the user before installing it. On managed PCs you may want to update through your own tools instead:

- **Per user:** tray icon > **Settings** > untick **Check for updates automatically**.
- **By file:** in `%LOCALAPPDATA%\ClaudeSwitcher\config.json`, set `"UpdateSource": "off"`, then restart the tray (tray > **Exit switcher**, then Start menu > **Claude Switcher (tray)**).

## What it touches

| Where | What |
|---|---|
| `%LOCALAPPDATA%\ClaudeSwitcher` | The program, `config.json` (account names and settings), `switcher.log`, and each parked account's saved Claude data (`profiles\`) and backups |
| Claude's own data folder | Swapped with a parked account's copy when the user switches |
| Start menu > Claude Switcher | The tray shortcut, one shortcut per account, and the uninstaller |
| Desktop | One **Claude (name)** shortcut per account |
| The user's Startup folder | A shortcut, so the tray starts at sign-in |
| `HKCU` only | The standard uninstall entry; and, only if the user turns on **link routing**, a small link-router registered as a browser for the current user |

**Network:** `api.github.com` and `github.com` once a day for update checks (can be turned off). Links to claude.ai open only when the user picks them from the tray menu. Nothing about the user or their accounts is sent anywhere.

**What it controls:** it closes and reopens the Claude desktop app to switch accounts, and warns first if a Claude Code session is running. It never reads or changes passwords or sign-in tokens; saved sign-ins keep Claude's own Windows (DPAPI) protection. Details: [Security](OVERVIEW.md#security).

## Uninstall

Windows Settings > Apps > **Claude Switcher** > Uninstall, or silently:

```
"%LOCALAPPDATA%\ClaudeSwitcher\unins000.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
```

This removes the program, tray icon, shortcuts, link routing and settings. Claude stays signed in to whichever account is open. **Saved accounts and backups are kept** in `%LOCALAPPDATA%\ClaudeSwitcher\profiles`, so a reinstall brings them back; delete that folder to remove them.
