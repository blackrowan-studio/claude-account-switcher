<p align="center">
  <img src="docs/images/banner.png" alt="Claude Switcher: One Windows login. All your Claude accounts. A Blackrowan Studio project." width="100%">
</p>

<h1 align="center">Claude Account Switcher</h1>

<p align="center"><b>Switch the Claude desktop app between accounts, for example Work and Personal, in about two seconds, without signing out.</b></p>

<p align="center">
  <a href="https://github.com/blackrowan-studio/claude-account-switcher/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/blackrowan-studio/claude-account-switcher?style=for-the-badge&label=release&color=c42824"></a>
  <a href="https://github.com/blackrowan-studio/claude-account-switcher/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/blackrowan-studio/claude-account-switcher/total?style=for-the-badge&color=3a3b42"></a>
  <a href="https://github.com/blackrowan-studio/claude-account-switcher/actions"><img alt="Build" src="https://img.shields.io/github/actions/workflow/status/blackrowan-studio/claude-account-switcher/build.yml?branch=main&style=for-the-badge&label=build"></a>
  <a href="#-download-and-install"><img alt="Windows 10 and 11" src="https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=for-the-badge"></a>
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/License-MIT-c9a249?style=for-the-badge"></a>
  <a href="https://github.com/sponsors/TheRealBlackrowan"><img alt="Sponsor" src="https://img.shields.io/badge/%E2%99%A5%20Sponsor-TheRealBlackrowan-ec6cb9?logo=githubsponsors&logoColor=white&style=for-the-badge"></a>
</p>

<p align="center">
  <a href="https://github.com/blackrowan-studio/claude-account-switcher/releases/latest"><b>⬇ Download for Windows</b></a> &nbsp;·&nbsp;
  <a href="docs/OVERVIEW.md">Guide</a> &nbsp;·&nbsp;
  <a href="CHANGELOG.md">What's new</a> &nbsp;·&nbsp;
  <a href="https://github.com/blackrowan-studio/claude-account-switcher/issues/new/choose">Report a problem</a>
</p>

> This is a free community tool. It is NOT made or supported by Anthropic.

**Who it's for:** anyone with more than one Claude account on one Windows PC, such as a work account and a personal one. At a firm, it keeps company work, connectors and files on the work account, and personal use separate, without signing out and back in.

---

The Claude desktop app holds one signed-in account at a time. Moving between a work and a personal account normally means signing out and back in, approving things again, and risking work or connectors landing on the wrong account. Claude Account Switcher keeps a saved copy of each account's sign-in on your PC and swaps them for you.

## ⬇ Download and install

**Needs:** Windows 10 or 11, and the Claude desktop app from [claude.ai/download](https://claude.ai/download), signed in to one of your accounts.

1. **[Download the latest release](https://github.com/blackrowan-studio/claude-account-switcher/releases/latest)** — the file is called ``ClaudeSwitcher-Setup-<version>.exe``.
2. Open Claude and make sure it's signed in to one of your accounts.
3. Run the setup file (Windows will show two safety prompts — [see below](#windows-will-warn-you-twice--thats-normal)). Name the account Claude is signed in to now (e.g. **Work**) and your other account(s) (e.g. **Personal**), then click through.

<img src="docs/images/setup-names.png" alt="Setup asks for a name for the account Claude is signed in to (Work) and your other accounts (Personal)" width="480">

*Setup's account-names page (illustration).*

That's it — no zip files, no scripts to run, no admin rights. You get:

- The switcher's icon (two curved arrows) by the clock (look under the **^** arrow) with a colored letter badge for the open account (**W**, **P**, …). Right-click it to switch.
- **Ctrl+Alt+F8** to switch to your next account (on laptops where F8 is a media key, add **Fn**).
- A **"Now on …"** pop-up after every switch.
- **Claude (Work)** and **Claude (Personal)** shortcuts on your desktop and in the Start menu.
- The tray icon starts by itself when you sign in to Windows.

<p>
  <img src="docs/images/tray-icon.png" alt="The switcher's icon in the Windows tray: its icon with a colored letter badge" height="120">
  &nbsp;&nbsp;
  <img src="docs/images/tray-menu.png" alt="Right-click menu of the switcher's tray icon: switch accounts, web, settings, backups and more" height="300">
</p>

*Left: the switcher's icon in the tray, with the badge for the open account. Right: its right-click menu.*

**First switch to a new account:** Claude closes and reopens signed out. Sign in once — from then on it's saved.

### Windows will warn you twice — that's normal

Claude Account Switcher is new and free, so it isn't code-signed (signing certificates cost hundreds of dollars a year), and not many people have downloaded it yet. Microsoft Defender SmartScreen warns about any file like that. **The warnings don't mean anything was found wrong with the file** — only that Windows hasn't seen it often. You'll usually see two prompts:

**1. While downloading, in Microsoft Edge:** *"`ClaudeSwitcher-Setup-<version>.exe` isn't commonly downloaded. Make sure you trust `ClaudeSwitcher-Setup-<version>.exe` before you open it."*
In Edge's Downloads panel, point at the file, click **…** (More actions) → **Keep** → **Show more** → **Keep anyway**. Other browsers often download it without asking.

<img src="docs/images/edge-download-warning.png" alt="Edge: ClaudeSwitcher-Setup-1.4.exe isn't commonly downloaded" width="328">

**2. When you run it:** *"Windows protected your PC."*
Click **More info** → **Run anyway**.

<img src="docs/images/smartscreen-steps.png" alt="Windows protected your PC: click More info, then Run anyway" width="720">

*What it looks like (illustration).*

These warnings fade as more people download each release. Each new version is a new file, so they can come back for a while after a release. Updates installed from inside the app usually don't show them, because the app downloads and checks the file itself.

**Want to check it's safe yourself?** All the source is in this repository. Paste it into any AI assistant (or have someone you trust read it) and ask what it does. Every installer on the Releases page is built from this source by GitHub itself — see [the build workflow](.github/workflows/build.yml) and each release's build log.

## ✦ What it does

- **Switch accounts** from the tray menu, the hotkey, or the desktop shortcuts. Each account keeps its own sign-in, settings, connector permissions and local Cowork / Claude Code sessions. Chat history lives online and is never touched.
- **Safe swaps.** Every switch closes Claude fully, checks nothing it's about to move is in use (and cancels *before* moving anything if it is), records each move, and puts everything back if any step fails. It never deletes account data.
- **Web browser per account.** Pick a Chrome or Edge profile for each account; *Open Claude on the web* and *Open Connectors page* open the right one.
- **Link routing.** Optional: Claude's **Connect** buttons and other links open in the current account's browser, so connectors attach to the right account. Every other link keeps opening in your usual browser.
- **Busy warning** before a switch would stop a running Claude Code session.
- **Safety check after Claude updates** — stops before moving anything if Claude's data layout changed.
- **Automatic backups** of saved accounts (newest 3, at most daily), one-click restore, and *Free up space*.
- **Updates from GitHub**, checked once a day. Nothing installs without your click: **Update now**, **Postpone 1–30 days**, or **Ignore** a version. Every download is checked against the SHA-256 digest GitHub publishes for it before it runs.

Full guide — setup, every menu item, link routing, backups, settings and troubleshooting, and *why* each feature exists: **[docs/OVERVIEW.md](docs/OVERVIEW.md)**.
What changed in each version: **[CHANGELOG.md](CHANGELOG.md)** (also in the tray menu → *What's new*).

## Important

- Always switch with the tray icon, the hotkey or the shortcuts. **Don't use "Log out" inside Claude** — that signs out whichever account is open.
- Switching closes Claude. A Claude Code session running in the app stops (you're warned first). Cowork tasks keep running in the cloud but can't use this PC until you switch back to that account.
- Check your organization's rules before adding a personal account on a work-managed PC.

## Uninstall

Start menu → **Claude Switcher** → **Uninstall Claude Switcher** (or Windows Settings → Apps). Claude stays signed in to whichever account is open. Your other saved accounts and backups are kept in `%LOCALAPPDATA%\ClaudeSwitcher` — reinstall and they come back, or delete that folder yourself.

## Problems?

Right-click the tray icon → **Show status…** and click **Copy to clipboard**, then [open an issue](https://github.com/blackrowan-studio/claude-account-switcher/issues) and paste it in. **View log** in the same menu shows every switch.

## Works well with

**[Claude Wake](https://github.com/blackrowan-studio/claude-wake)** — say "Hey Claude" to open Claude in voice mode, and "Hey switch" to switch accounts hands-free.

## ♥ Support

Claude Account Switcher is free, and always will be. If it's useful to you, you can help keep it maintained by **[sponsoring the project on GitHub](https://github.com/sponsors/TheRealBlackrowan)**. Thank you!

## About

Claude Account Switcher was designed and directed by **Noel Mabry** and built with AI assistance (developed in collaboration with Claude). All design, feature and release decisions are the author's.

"Claude" and "Anthropic" are trademarks of Anthropic, PBC. This project isn't affiliated with or endorsed by Anthropic.

## License

[MIT](LICENSE) — free to use, copy, modify and share.
