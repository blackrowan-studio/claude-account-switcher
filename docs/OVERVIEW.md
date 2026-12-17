# Claude Account Switcher – Overview

Claude Account Switcher lets one Windows login run the Claude desktop app with two or more Claude accounts, such as Work and Personal, and switch between them in about two seconds without signing out.

It's a small PowerShell tool that sits in the system tray, installed by an ordinary setup program. It is **not made or supported by Anthropic**. This guide covers version 1.4.

- [What it is](#what-it-is)
- [Install, first switch and uninstall](#install-first-switch-and-uninstall)
- [The tray icon and its menu](#the-tray-icon-and-its-menu)
- [Everyday use](#everyday-use)
- [Link routing](#link-routing-claudes-links-in-each-accounts-browser)
- [Backups, restore and free up space](#backups-restore-and-free-up-space)
- [Updates and rolling back](#updates-and-rolling-back)
- [Security](#security)
- [Settings reference](#settings-reference)
- [Troubleshooting](#troubleshooting)

## What it is

The Claude desktop app keeps one signed-in account at a time, and everything that makes up that sign-in lives in one folder on your PC. The switcher keeps a saved copy of that folder for each account and swaps them when you switch:

| Location | What's there |
|---|---|
| `%LOCALAPPDATA%\Claude-Data\<app id>` | The account Claude is using right now |
| `%LOCALAPPDATA%\ClaudeSwitcher\profiles\<name>` | Your other accounts, parked until you switch to them |
| `%LOCALAPPDATA%\ClaudeSwitcher\backups\<name>` | Up to 3 backups of each parked account |
| `%LOCALAPPDATA%\ClaudeSwitcher\config.json` | Your account list and settings |
| `%LOCALAPPDATA%\ClaudeSwitcher\switcher.log` | A record of every switch, backup and update check |
| `%LOCALAPPDATA%\ClaudeSwitcher\router` | The link router (only when link routing is on) |
| `%LOCALAPPDATA%\ClaudeSwitcher\router.log` | One line per link the router handled |
| `%LOCALAPPDATA%\ClaudeSwitcher\RELEASE-NOTES.txt` | What changed in each version, with dates |

Each account keeps its own sign-in, settings, connector permissions and local Cowork / Claude Code sessions. Chat history lives online at claude.ai, so switching never touches it. The Cowork virtual machine image is the same for every account and stays in place.

**Why you'd want it:** the Claude desktop app opens connector sign-ins and other web pages in your default browser, and only one account can be signed in at a time. Without the switcher, moving between work and personal means signing out and back in, re-approving things, and risking connectors landing on the wrong account.

## Install, first switch and uninstall

Setup takes about two minutes and needs Windows 10 or 11 and the Claude desktop app from [claude.ai/download](https://claude.ai/download), signed in to one of your accounts.

1. Download `ClaudeSwitcher-Setup-<version>.exe` from the [Releases page](https://github.com/blackrowan-studio/claude-account-switcher/releases/latest). If Edge says it **"isn't commonly downloaded"**, point at the file in the Downloads panel and click **… → Keep → Show more → Keep anyway** (see below).
2. Open Claude and make sure it's signed in to one of your accounts.
3. Run the setup file. If Windows shows **"Windows protected your PC"**, click **More info → Run anyway** (see below).
4. Name the account that's signed in now (for example **Work**), then name your other account(s) (for example **Personal**; separate several with commas). Click through to finish.

![Setup's account-names page (illustration)](images/setup-names.png)

Setup installs for your Windows user only, needs no admin rights, and never opens a console window. It gives you:

- The tray icon by the clock (look under the **^** arrow). It starts automatically when you sign in to Windows.
- **Claude (Work)** and **Claude (Personal)** shortcuts on the desktop and in the Start menu. Each one opens Claude on that account, switching first if needed.
- The **Ctrl+Alt+F8** shortcut to switch to your next account.

![Edge: "isn't commonly downloaded"](images/edge-download-warning.png)

![Windows protected your PC: More info, then Run anyway (illustration)](images/smartscreen-steps.png)

**Why Windows warns (twice):** Microsoft Defender SmartScreen warns about programs that aren't code-signed and that it hasn't seen downloaded often. Code-signing certificates cost hundreds of dollars a year, and this is a free app, so it isn't signed. The warnings don't mean anything was found wrong with the file. You'll usually see one in Edge while downloading ("isn't commonly downloaded") and one when you run it ("Windows protected your PC"). They fade as more people download each release; each new version is a new file, so they can come back for a while after a release. Updates installed from inside the switcher usually don't show them, because it downloads and checks the file itself. The full source is in the repository; you're welcome to give it to any AI assistant (or a person you trust) and ask what it does. Every installer on the Releases page is built from that source by GitHub's own build machines.

**First switch to a new account:** Claude closes and reopens signed out. Sign in to that account once. From then on it's saved and opens already signed in.

**Already installed?** Running a newer setup keeps your accounts and settings, updates the tool and restarts the tray icon. It skips the account-names page.

**Uninstall:** Start menu → Claude Switcher → **Uninstall Claude Switcher** (or Windows Settings → Apps). Claude stays signed in to whichever account is open. Your other saved accounts and backups are kept in `%LOCALAPPDATA%\ClaudeSwitcher`, so a reinstall brings them back; delete that folder yourself if you don't need them.

**Important:** always switch with the tray icon, the hotkey or the desktop shortcuts. Don't use **Log out** inside Claude: that signs out whichever account is open.

## The tray icon and its menu

**The icon.** It's the switcher's own icon (two curved arrows around red rowan berries) with a colored letter badge for the account that's open: blue **W** for the first account (Work), green **P** for the second (Personal); more accounts get purple, red, teal and gold. Hover over it to see the account name and the shortcut, for example *Claude: Work (Ctrl+Alt+F8 to switch)*. After every switch a pop-up says **Now on Personal** (or whichever account).

![The switcher's icon in the Windows tray, with a colored letter badge](images/tray-icon.png)

**Finding the icon.** Click the **^** arrow by the clock. The Claude app has its own icon there too, without a badge, so you'll usually see two. Drag the switcher's icon onto the taskbar to keep it visible.

![The switcher's tray menu](images/tray-menu.png)

After a switch to Personal, the header, the tick and the shortcut move to match, and the badge turns green:

![The tray menu after switching to Personal](images/tray-menu-personal.png)

The Settings submenu:

![The Settings submenu](images/settings-menu.png)

The Backups and space submenu (the green **P** badge by the clock shows Personal is open):

![The Backups and space submenu](images/backups-menu.png)

**The menu, top to bottom:**

| Menu item | What it does |
|---|---|
| Claude Switcher 1.5 - on Work | Header: the switcher version and the account Claude is on now |
| Version x.y available - update... | Only shown when a newer release is on GitHub. Opens the update window (see [Updates](#updates-and-rolling-back)) |
| Switch to Work / Switch to Personal | Closes Claude, swaps accounts and reopens it. The tick marks the current account; the shortcut is shown next to the account it would switch to |
| Open Claude on the web | Opens claude.ai in the browser and browser profile you picked for the current account |
| Open Connectors page | Opens claude.ai's Connectors page in that same browser, so new connectors attach to the right account |
| Finish link routing: set it as default browser... | Only shown in bold when link routing is on but isn't the default browser (not set yet, or Windows took it back). Opens Settings so you can click Set default |
| Settings > Web browser for *account* | Lists your Chrome and Edge profiles (name and email). Pick the one signed in to that Claude account |
| Settings > Open the web after switching | When ticked, every switch also opens claude.ai in the new account's browser |
| Settings > Open Claude's links in each account's browser | When ticked, the Claude app's Connect buttons and links open in the current account's browser (see [Link routing](#link-routing-claudes-links-in-each-accounts-browser)) |
| Settings > Status: ... | Read-only line under the link routing item: off, on (default browser), or on but not the default browser yet |
| Settings > View link router log | Opens router.log: one line per link, showing where it went and why |
| Settings > Warn before closing a running Claude Code session | When ticked (default), switching asks first if a Claude Code session is running in the app |
| Settings > Check for updates automatically | When ticked (default), the switcher looks for a newer release on GitHub once a day |
| Settings > Check for updates now | Checks immediately and shows the update window even for a version you ignored or postponed |
| Settings > Detailed logging (for bug reports) | Adds extra detail to the log while it's on. Turn it on, make the problem happen again, then use Report a problem |
| Settings > Edit settings file (advanced) | Opens `config.json` in Notepad (see [Settings reference](#settings-reference)) |
| Backups and space > Back up saved accounts now | Backs up every account that isn't open right now |
| Backups and space > Restore a saved account | Lists each account's backups by date; pick one to restore it |
| Backups and space > Open backups folder | Opens `%LOCALAPPDATA%\ClaudeSwitcher\backups` |
| Backups and space > Free up space | Clears browser caches of the accounts you're not using and says how much it freed |
| Add an account... | Adds another account name (for example a client account). Switch to it and sign in once |
| View log | Opens `switcher.log` in Notepad |
| Show status... | Opens a window with what the switcher detects (version, accounts, link routing, updates) and a Copy to clipboard button for reporting problems |
| Report a problem... | Makes one text file on your Desktop, then emails it, opens the GitHub issue form, or just saves it. Names and email addresses are blanked out first |
| What's new (release notes) | Opens the release notes: every version, the date it was released and what it changed |
| Exit switcher | Closes the tray icon. Claude keeps running; Start menu > Claude Switcher (tray) brings it back |

## Everyday use

A switch takes about 2 seconds plus Claude's own start-up time.

**What happens on a switch:**

1. If a switch finished in the last 10 seconds, the request is ignored (see *Switch cooldown* below).
2. If a Claude Code session is running in the Claude app, you're asked whether to go ahead, because closing Claude stops it. Cowork tasks don't trigger this: they keep running (see below).
3. If Claude has updated itself since the last switch, the switcher first checks that Claude still keeps its data where expected. If not, it stops before moving anything and says why.
4. Claude is closed (a 2-second polite close, then a forced close).
5. Browser cache folders are cleared (Claude rebuilds them). They're never moved between accounts.
6. It checks nothing it's about to move is in use. If something is, it cancels before moving anything and reopens Claude on the same account.
7. It moves the current account out and the other one in, recording each move. If any step fails, it puts everything back the way it was.
8. Claude reopens on the new account, and a **Now on ...** pop-up confirms it.
9. In the background, the account you just left is backed up (at most once a day).

**Ways to switch:** the tray menu, **Ctrl+Alt+F8** (cycles to the next account; on laptops where F8 is a media key, hold Fn too), or the **Claude (name)** desktop and Start menu shortcuts.

**Switch cooldown (new in 1.4).** A second switch request within 10 seconds of a switch is ignored. Why: a voice command heard twice (for example "Hey switch" in [Claude Wake](https://github.com/blackrowan-studio/claude-wake)) used to start a second switch the moment the first finished, closing the Claude that had just opened while it still held its cache files, and the switch failed with "Access is denied". Change the time with the `SwitchCooldownSeconds` setting; 0 turns it off.

**Why caches stay behind (new in 1.4).** Cache, Code Cache, GPUCache and similar folders hold throwaway files that Claude rebuilds. They were also the files most likely to still be held open by a closing helper process, which could make a whole switch fail. Not moving them makes switches more reliable and changes nothing about what each account keeps.

**What a switch does to running work:**

| Running when you switch | What happens |
|---|---|
| Cowork task | Keeps running in the cloud and finishes on its own. Until you switch back to that account it can't use this PC: local files, the built-in browser and computer use |
| Claude Code session in the Claude app | Stops, because it runs on this PC. The switcher warns you first |
| Chat | Nothing is lost: chats are stored online |

**Web browser per account.** Claude's **Connect** buttons always open your Windows default browser, whatever Claude account that browser is signed in to. That's how a connector ends up on the wrong account. Fix it once:

1. Right-click the tray icon > **Settings > Web browser for Work** and pick the Chrome or Edge profile signed in to your work Claude account. Do the same for Personal.
2. To add or reconnect a connector, use **Open Connectors page** from the tray, or turn on link routing (next section) so the app's own Connect button opens the right browser too. Connectors belong to your account, so one added on the web appears in the desktop app automatically.

Tip: in Edge, Settings > Profiles > Profile preferences > **Default profile for external links** decides which Edge profile the app's own links open in. Set it to the profile you use for your main account.

## Link routing: Claude's links in each account's browser

With link routing on, a connector sign-in started in the Claude app opens in the browser you set for the account Claude is on. On Personal it opens, say, Chrome; on Work it opens Edge; so the connector lands on the right Claude account.

**Why it was added.** Claude's Connect buttons hand the sign-in page to the Windows default browser, and Windows has one default per login. With Edge as the default, connecting something while Claude was on Personal opened Edge, where the *other* Claude account was signed in. The connector then attached to the wrong account or failed. The switcher can't simply change the default browser on each switch: since the February 2024 updates, Windows blocks programs from changing it (a driver called UCPD.sys guards that setting). Only you can change it, in Settings, so you're asked to do that once.

**How it works.** You set a small **Claude Switcher Link Router** as your default browser. For each link, it checks which account Claude is on and passes the link along:

| Link | Opens in |
|---|---|
| Opened by the Claude app (Connect buttons, links in chats) | The browser and profile set for the account Claude is on now |
| Any claude.ai, claude.com or anthropic.com link, from anywhere | The same |
| Everything else (email, chat apps, other programs) | Your usual browser, exactly as before |

Switching accounts needs nothing extra. The router is built on your PC from the switcher's own code the first time you turn this on; nothing is downloaded. It lives in `%LOCALAPPDATA%\ClaudeSwitcher\router`.

**Set it up (about a minute):**

1. Pick a browser for each account: right-click the tray icon > **Settings > Web browser for Work** and choose the profile signed in to your work Claude account. Do the same for **Personal**.
2. Right-click the tray icon > **Settings > Open Claude's links in each account's browser**, then **Yes**. It takes a few seconds while it builds the router.
3. Windows Settings opens on **Claude Switcher Link Router**. Click **Set default** at the top. If Settings doesn't open on it, go to **Settings > Apps > Default apps**, search **Claude Switcher** and click **Set default** there.
4. Test it. Press Win+R, paste `https://example.com` and press Enter: it should open in your usual browser. Then, on Personal, click **Connect** on any connector in Claude: it should open in Personal's browser.

**Check it's working.** Right-click the tray icon > **Settings**: the **Status** line under the link routing item should say **on (default browser)**. **Settings > View link router log** shows one line per link: the time, where it went and why, for example `-> Personal (chrome.exe / Default) from Claude`.

**If Windows takes it back.** A Windows or browser update can reset the default browser. The tray menu then shows **Finish link routing: set it as default browser...** in bold; click it and click **Set default** again.

**Turn it off.** Untick the same menu item. Settings opens on your usual browser; click **Set default** for it. Until you do, links still open in your usual browser. The router is removed once it's no longer the default, and uninstalling the switcher does the same.

## Backups, restore and free up space

Every saved account is backed up automatically, so a bad Claude update or a failed switch means a restore, not a fresh sign-in.

**Backups.** After you switch away from an account, it's copied in the background to `%LOCALAPPDATA%\ClaudeSwitcher\backups\<account>\<date-time>`. At most one automatic backup per account per day; the newest 3 are kept. Backups leave out browser caches and large program files Claude downloads again by itself, so they stay small. The account Claude is using is never backed up while open: switch away first, or use **Back up saved accounts now** for the parked ones.

**Restore.** Tray > **Backups and space > Restore a saved account > account > date**. You can only restore an account that isn't open. Whatever the restore replaces is set aside in `profiles\_replaced-...`, never deleted. If the backup's sign-in has since expired, Claude asks you to sign in once.

**Free up space.** Each account can hold 100–200 MB of browser cache. **Free up space** empties the caches of the accounts you're not using; Claude rebuilds them the next time you use that account. Your sign-in and settings aren't touched.

## Updates and rolling back

The switcher checks this repository's [Releases page](https://github.com/blackrowan-studio/claude-account-switcher/releases) once a day and never installs anything without your click.

**The update window** has three choices:

![The update window: Update now, Postpone for N days, or Ignore (illustration)](images/update-window.png)

| Choice | What happens |
|---|---|
| Update now | Downloads the new setup program, checks it, installs it and restarts the tray icon. Claude and your accounts aren't touched |
| Postpone for 1-30 days | You pick the number of days; you're asked again on that date |
| Ignore x.y | You're never asked about that version again, but a newer one is still offered |

Closing the window with X asks again at the next daily check. The tray menu always shows **Version x.y available - update...** while one is waiting, so you can update whenever you like.

**How a download is checked.** The switcher only downloads from this repository's Releases page, over HTTPS. GitHub computes a SHA-256 digest (a fingerprint) of every file attached to a release and publishes it on the release page and through its API. Before running the downloaded setup program, the switcher computes the file's SHA-256 itself and compares the two. If they don't match, the file is deleted and nothing is installed.

**Why not signing keys any more?** Earlier versions were shared through a network drive that many people could write to, so each release was signed with a key that only existed on the publisher's PC. On GitHub, only the repository owner can publish a release, and every installer is built from the public source by GitHub's own build machines, so the HTTPS download plus GitHub's digest does the same job.

**Skipping versions is fine.** If you postponed 1.4 and 1.5 comes out, you're offered 1.5 and go straight to it. Your accounts and settings carry forward, and any one-time changes from the versions you skipped still run.

**Turning checks off.** Untick **Settings > Check for updates automatically**. **Check for updates now** still works whenever you want it.

**Rolling back.** Every release stays on the [Releases page](https://github.com/blackrowan-studio/claude-account-switcher/releases). Download an older setup program and run it. Your accounts and backups are kept; settings added by newer versions may need setting again.

**What changed in each version.** Every release ships with the release notes ([CHANGELOG.md](../CHANGELOG.md)): each version, the date it was released and what it changed or fixed, newest first. Open them from the tray menu > **What's new (release notes)**.

**Upgrading from 1.3 or earlier.** Older versions checked a shared folder for updates and won't see GitHub releases. Install 1.4 once from the Releases page; your accounts and settings are kept, and updates come from GitHub after that.

## Security

The switcher never sees your password or reads your sign-in token. The only thing it sends over the network is the daily update check to GitHub (which you can turn off). It doesn't collect or send anything about you. Your saved accounts get the same Windows protection as Claude's own data, but there are more copies of them.

**What it touches.** It only moves and copies Claude's own data folder on your PC, plus its own folder in `%LOCALAPPDATA%\ClaudeSwitcher`.

**How a saved sign-in is protected.** The Claude desktop app is built on Electron, which on Windows protects stored secrets with Windows DPAPI: only someone signed in to the same Windows account can normally decrypt them. The switcher keeps that protection intact because it only moves the files. This assumes Claude uses Electron's standard protection; that can't be confirmed from outside the app.

| Who | Can they use your saved Claude sign-in? |
|---|---|
| Someone who copies the files to a USB drive or another PC | No - they can't decrypt them without your Windows login |
| Another person with their own Windows account on your PC | No - the folder and the encryption are tied to your account |
| A program running as you (malware, a malicious script) | Yes - same as your browser logins. Electron's docs say this protection doesn't cover other apps in the same user session |
| Someone who tampers with a download on its way to you | No - the download must match GitHub's SHA-256 digest, or it's deleted |

**What's different from not using the switcher:**

- **More copies.** One saved sign-in per account, plus up to 3 backups each, instead of one. All are protected the same way.
- **Parked accounts stay signed in.** Switching away doesn't sign an account out; its session stays valid until it expires. If you think your PC is compromised, also sign out of all sessions from claude.ai settings.
- **Updates run as you.** An update installs code that runs under your Windows login. That's why every download is checked before it runs, and why each installer is built from the public source.

**What's in the switcher's own files.** `config.json` holds account names, settings and the names and emails of the browser profiles you picked. `switcher.log` holds dates, folder paths, account names and those browser profile labels. Neither holds a password, token or anything that signs you in.

**Recommendations:**

- Keep antivirus current and don't run day-to-day as an administrator.
- Don't add `claude_desktop_config.json` or sign-in files to **ExtraSharedItems** (see below).

## Settings reference

Most settings are in the tray menu; the rest are in `config.json` (tray > Settings > Edit settings file). After editing the file, restart the tray: **Exit switcher**, then Start menu > **Claude Switcher (tray)**.

| Setting | Default | What it does |
|---|---|---|
| Hotkey | Ctrl+Alt+F8 | Shortcut to switch to the next account. Use Ctrl/Alt/Shift/Win + a key; empty turns it off |
| BusyMinutes | 2 | Warn before switching while a Claude Code session is running; 0 = never warn (same as the tray option) |
| GraceSeconds | 2 | How long to wait for Claude to close politely before forcing it |
| SwitchCooldownSeconds | 10 | Ignore another switch request this many seconds after a switch; 0 turns it off |
| BackupKeep | 3 | Backups kept per account; 0 turns backups off |
| BackupEveryHours | 24 | At most one automatic backup per account in this many hours |
| OpenWebAfterSwitch | false | Also open claude.ai in the account's browser after each switch |
| UpdateSource | (empty) | Empty = check GitHub releases once a day; `off` = no checks (same as the tray option) |
| ExtraSharedItems | (empty) | Advanced: items in Claude's data folder every account shares instead of swapping. Leave empty unless you're sure an item isn't tied to an account. Never add `claude_desktop_config.json` (it holds per-account folder permissions) or anything holding a sign-in (Local State, Network, Preferences, Local Storage, IndexedDB) |
| LinkRouter | false | Link routing on or off (same as the tray option) |
| EverydayBrowser | (set when turned on) | How non-Claude links are opened: your default browser at the moment you turned link routing on |

## Troubleshooting

| Message or problem | What to do |
|---|---|
| Switch cancelled - nothing was changed ... file is still in use | Another program had a Claude file open. Nothing moved and Claude reopened on the same account. Wait a few seconds and try again; if it keeps naming the same file, report it with the log |
| Claude did not fully close | Nothing changed. Wait a few seconds and try again |
| Claude was updated ... and its data doesn't look the way the switcher expects | Nothing changed. Check for a newer switcher, or report it with the log |
| Switched, but Claude asks you to sign in to an account you'd saved | Sign in again; nothing else is affected. Then report it with the log |
| "Just switched - a repeated switch request was ignored" | A second switch request came within 10 seconds of a switch. Nothing is wrong; switch again in a few seconds if you meant to |
| The shortcut is already used by another program | Pick another one with the Hotkey setting |
| Two icons by the clock | Normal. One is the Claude app itself; the curved-arrows one with the colored letter badge is the switcher. Right-click it to switch |
| The update check can't reach GitHub | Check your internet connection. Some company networks block api.github.com; you can always download new versions from the Releases page yourself |
| "The downloaded update didn't match the checksum" | The download was damaged or changed on the way. Nothing was installed. Try again later, or download the setup program from the Releases page |
| A connector sign-in still opens in the wrong browser | Check tray > Settings > View link router log. Not listed at all: the router isn't the default, so click Finish link routing in the tray menu. Listed as everyday browser: pick a browser for that account under Settings > Web browser for ... |
| Couldn't build the link router | Antivirus or a company policy blocked it. Nothing was changed; report it with the log |
| Edge says the setup file "isn't commonly downloaded" | Normal for a new free app. In Edge's Downloads panel, point at the file and click **… → Keep → Show more → Keep anyway** |
| "Windows protected your PC" when running setup | Normal for an app that isn't code-signed. Click **More info → Run anyway** |
| Setup says it couldn't finish setting up | Usually Claude isn't installed or isn't signed in. Open Claude, sign in to one of your accounts, then run setup again |

To see what the switcher found or did: tray > **Show status...** (version, accounts, link routing, updates and more; **Copy to clipboard** puts it all in one paste), or tray > **View log**. No PowerShell needed. To report a problem, [open an issue](https://github.com/blackrowan-studio/claude-account-switcher/issues) and paste the status in.

### Command line (optional, advanced)

Everything is in the tray menu, but the script also runs from PowerShell:

```
$s = "$env:LOCALAPPDATA\ClaudeSwitcher\ClaudeSwitcher.ps1"
powershell -ExecutionPolicy Bypass -File $s                          # show status (changes nothing)
powershell -ExecutionPolicy Bypass -File $s -Switch Personal         # switch accounts
powershell -ExecutionPolicy Bypass -File $s -AddProfile "Client A"   # add an account
powershell -ExecutionPolicy Bypass -File $s -Web -Page connectors    # open claude.ai in this account's browser
powershell -ExecutionPolicy Bypass -File $s -ListBrowsers            # browser profiles and assignments
powershell -ExecutionPolicy Bypass -File $s -Backup Personal         # back up a saved account now
powershell -ExecutionPolicy Bypass -File $s -CheckUpdate             # look for a newer version
powershell -ExecutionPolicy Bypass -File $s -LinkRouter status       # link routing: on | off | status
```

## Publishing a release (maintainers)

1. Raise `$AppVersion` in `src/ClaudeSwitcher.ps1` (for example `'1.5'`).
2. Add a dated entry at the top of `CHANGELOG.md`, like `## v1.5  (2027-01-15)`, saying what changed, what it fixed and why.
3. Commit and push. The **Build installer** workflow checks the script and builds the installer.
4. On GitHub: **Releases > Draft a new release**, tag `v1.5`, publish. The workflow builds `ClaudeSwitcher-Setup-1.5.exe` and attaches it to the release; switchers offer it at their next daily check.

The build refuses to run if the script doesn't parse, contains non-ASCII characters (Windows PowerShell 5.1 would misread them), has no changelog entry for its version, or the release tag doesn't match `$AppVersion`.
