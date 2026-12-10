# Claude Account Switcher - changelog

A running record of every release: the version, the date it was released
(YYYY-MM-DD), what changed, what each change fixed and why it was done.
Newest first. This file ships with every version and opens from the tray
menu > "What's new (release notes)". A release can't be built unless its
version has a dated entry here.


## v1.5  (2026-12-10)

- NEW: Report a problem... in the tray menu. It makes one text file on your
  Desktop with the switcher's version, status, settings and recent log, and
  then either opens an email to blackrowan.studio@gmail.com, opens the GitHub
  issue form, or just saves the file. Your Windows user name, PC name and
  email addresses are blanked out of the file first, and web addresses
  are cut to the site name (a full link can hold sign-in codes).
  With classic Outlook, the email opens with the report already attached.
  With anything else (new Outlook, Gmail in a browser), the email opens with
  the address, subject and message filled in, and a folder window shows the
  report file to drag in. (Other apps can't attach files in new Outlook.)
  FIXES: reporting a problem meant finding the log, copying the status and
  working out where to send them.
- NEW: Settings > Detailed logging (for bug reports). Adds extra detail to
  the log while it's on. Turn it on, make the problem happen again, then use
  Report a problem.


## v1.4.1  (2026-12-10)

- NEW: Its own icon, in the Blackrowan Studio style shared with Claude Wake,
  for setup, the tray, the Start menu and the account shortcuts.
  FIXES: earlier versions copied the Claude app's icon and used Anthropic's
  logo, which made the switcher look like an official Claude product. The old
  copy is removed when you update.
- CHANGED: Setup screens use the same dark Blackrowan Studio panel as Claude
  Wake.


## v1.4  (2026-12-09)

First public release on GitHub.

- NEW: One setup program (ClaudeSwitcher-Setup-1.4.exe) from the GitHub
  Releases page.
  FIXES: setting up meant unblocking a zip, extracting it and running a .cmd
  file in a console window. Setup now asks for your account names in its own
  window, installs for your Windows user only (no admin rights), and adds
  Start menu shortcuts and an uninstaller (Start menu, or Windows Settings >
  Apps). Nobody needs PowerShell or a command prompt.
- NEW: Updates come from GitHub Releases.
  FIXES: updates could only reach PCs that had one particular shared network
  drive. The tray now checks the GitHub Releases page once a day, downloads
  the new setup program over HTTPS, and only runs it if it matches the
  SHA-256 digest GitHub publishes for that file. Anything else is deleted and
  nothing is installed. Update now / Postpone 1-30 days / Ignore x.y work as
  before. "Set update folder..." is replaced by Settings > "Check for updates
  automatically" (untick it to stop checking).
  WHY: the old per-PC signing key only made sense for copies on a shared
  drive anyone could write to. On GitHub, only the repository owner can
  publish a release.
- FIX: A repeated switch request right after a switch could fail with
  "Access is denied" on a Cache file.
  FIXES: a voice command heard twice (for example "Hey switch" from Claude
  Wake) started a second switch the moment the first finished, closing the
  Claude that had just opened while it still held its cache files. Switch
  requests are now ignored for 10 seconds after a switch (setting:
  SwitchCooldownSeconds; 0 turns it off). Desktop shortcuts, the hotkey and
  the tray menu all follow it.
- CHANGE: Browser cache folders (Cache, Code Cache, GPUCache and similar) are
  no longer moved between accounts.
  FIXES: caches are throwaway files Claude rebuilds, and they were the files
  most likely to still be held open when a switch started. They're deleted
  where possible and otherwise left in place; account data moves exactly as
  before.
- CHANGE: Setup, documentation and messages no longer refer to a particular
  shared drive or organization.


## v1.3  (2026-11-26)

- FIX: Some switches took 20-25 seconds before Claude reopened.
  FIXES: the safety check that runs before every switch (making sure no
  program still has one of Claude's files open) was opening thousands of
  throwaway cache files one at a time. It already skipped Claude's main
  cache folders, but only at the top level - the Cowork preview keeps its
  own caches deeper down (Partitions\...\Cache, Code Cache, Service Worker
  caches), about 4,400 files on a typical PC. When Windows didn't already
  have those in memory (e.g. the first switch of the day), the check took
  up to 25 seconds; otherwise about half a second, which is why it was
  only sometimes slow. Cache folders are now skipped wherever they are,
  so the check looks at about 500 files instead of about 5,000. Caches
  still move with the account as before, and real account data is still
  checked - nothing about what gets switched has changed.


## v1.2  (2026-11-18)

- NEW: Link routing.
  FIXES: connector sign-ins opening in the wrong browser and attaching to the
  wrong Claude account. Claude's "Connect" buttons always opened the Windows
  default browser (e.g. Edge, signed in to Work), even while Claude was on
  Personal - so a Personal connector could sign in as Work, or fail. Now links
  from the Claude app open in the browser + profile set for the account Claude
  is on (e.g. Personal -> Chrome, Work -> Edge). Other links are unaffected.
  - Works through a small "Claude Switcher Link Router" that you set as the
    default browser once in Windows Settings. Windows blocks programs from
    changing the default browser themselves (UCPD.sys, Feb 2024 updates), so
    this one click has to be yours.
  - Only links from the Claude app and claude.ai / claude.com / anthropic.com
    links are routed. Everything else opens in your usual browser as before.
  - Turn on/off: tray > Settings > "Open Claude's links in each account's
    browser". A Status line under it says whether it's working.
  - If Windows or a browser update takes the default back, the tray shows
    "Finish link routing..." in bold.
  - Each routed link is logged: tray > Settings > View link router log.
  - Built on the PC from source the first time it's turned on; nothing is
    downloaded. Turning it off (or uninstalling) removes it once it's no
    longer the default browser.
- NEW: Show status... in the tray menu.
  FIXES: needing PowerShell to check the switcher. Shows what the switcher
  detects (version, accounts, link routing, updates, ...) with a
  "Copy to clipboard" button for sending to support.
- NEW: Release notes (this file), shipped with every version and shown from
  the tray menu > "What's new (release notes)".
  FIXES: no record of what changed between versions. Publishing now refuses
  to run unless the version being published has a dated entry here.
- FIX: Switcher pop-ups (questions, errors, confirmations) could open behind
  other windows, so a menu click looked like it did nothing. They now always
  open on top.


## v1.1  (2026-11-17)

WHY: v1.0 worked but was slow, had no safety net if something went wrong,
and had to be copied to each PC by hand for every change. Connectors could
also land on the wrong Claude account.

- Faster switching (about 2 seconds plus Claude's own start-up).
  FIXES: each switch waited about 10 seconds for Claude to close politely
  before force-closing it; Claude minimizes to the tray instead of quitting,
  so that wait was always wasted.
- Tray icon shows a colored letter badge for the open account; "Now on ..."
  pop-up after every switch; Ctrl+Alt+F8 switches to the next account.
  FIXES: no way to tell at a glance which account Claude was on.
- Web browser per account (Settings > Web browser for ...), with "Open Claude
  on the web" and "Open Connectors page" opening the right browser profile.
  Optional "Open the web after switching".
  FIXES: connectors added from the wrong browser attached to the wrong
  Claude account (the full fix for the app's own Connect buttons is v1.2).
- Busy warning before switching while a Claude Code session is running in
  the app.
  FIXES: switching silently killed running Claude Code sessions.
- Safety check after Claude updates: the switch stops before moving anything
  if Claude's data layout changed.
  WHY: a Claude update that moved its data could otherwise break a switch.
- Automatic background backups of saved accounts (newest 3, at most daily),
  restore from the tray, and "Free up space" to clear caches of accounts not
  in use.
  WHY: a failed switch or bad update meant signing in again from scratch.
- Signed updates from a shared network folder, checked once a day, with
  Update now / Postpone / Ignore. (Replaced by GitHub Releases in v1.4.)
  FIXES: every change had to be installed by hand on each PC. Signing made
  sure only releases from the publisher were installed.
- Settings file (config.json) for Hotkey, BusyMinutes, BackupKeep,
  BackupEveryHours, GraceSeconds, ExtraSharedItems and UpdateSource.


## v1.0  (2026-11-16)

WHY: the Claude desktop app only holds one signed-in account at a time, so
moving between a work and a personal Claude account meant signing out and
back in, re-approving things, and risking work landing on the wrong account.

- First release. Switch the Claude desktop app between saved accounts on one
  Windows login: tray icon, "Claude (<account>)" shortcuts, add accounts.
- Safe swaps: closes Claude fully, checks nothing is in use before moving,
  records every move and undoes all of them if anything fails, never deletes
  account data. The Cowork VM image stays shared.
- Install.cmd / Uninstall.cmd; uninstall keeps saved accounts.
