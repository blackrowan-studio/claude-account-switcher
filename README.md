<p align="center">
  <img src="docs/images/banner.png" alt="Claude Switcher: One Windows login. All your Claude accounts. A Blackrowan Studio project." width="100%">
</p>

<h1 align="center">Claude Account Switcher</h1>

<p align="center"><b>Switch the Claude desktop app between accounts, for example Work and Personal, in about two seconds, without signing out.</b></p>

<p align="center">
  <a href="https://github.com/blackrowan-studio/claude-account-switcher/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/blackrowan-studio/claude-account-switcher?label=release&style=flat-square&labelColor=16171b&color=3a3b42&logo=data:image/svg%2bxml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9Ii0zNyAtMzcgNzMgNzMiPjxwYXRoIGQ9Ik0wLjkgNC4xIDUuNSAzLjEgOS42IDEuMSAxMy4xIC0xLjcgMTUuNyAtNS4yIDE3LjQgLTkuMSAxOC4xIC0xMy4yIDE3LjggLTE3LjMgMTYuNiAtMjEuMCAxNC42IC0yNC4zIDEyLjAgLTI3LjAgOC45IC0yOC45IDUuNSAtMzAuMCAyLjAgLTMwLjIgLTEuMyAtMjkuNyAtNC4yIC0yOC40IC02LjggLTI2LjUgLTguNyAtMjQuMSAtOS45IC0yMS41IC0xMC41IC0xOC43IC0xMC40IC0xNS45IC05LjcgLTEzLjQgLTguNCAtMTEuMiAtNi43IC05LjQgLTQuNyAtOC4yIC0yLjYgLTcuNSAtMC40IC03LjMgMS42IC03LjcgMy40IC04LjQgNC44IC05LjYgNS45IC0xMS4wIDYuNSAtMTIuNSA2LjggLTE0LjAgNi42IC0xNS41IDYuMSAtMTYuNyA1LjQgLTE3LjggNC41IC0xOC41IE0wLjkgNC4xIC0wLjUgOC41IC0wLjkgMTMuMSAtMC4xIDE3LjUgMS42IDIxLjUgNC4xIDI0LjkgNy4zIDI3LjYgMTAuOSAyOS40IDE0LjggMzAuMiAxOC43IDMwLjIgMjIuMyAyOS4yIDI1LjUgMjcuNSAyOC4xIDI1LjEgMzAuMSAyMi4yIDMxLjMgMTkuMSAzMS42IDE1LjggMzEuMiAxMi43IDMwLjIgOS45IDI4LjUgNy40IDI2LjMgNS41IDIzLjkgNC4zIDIxLjMgMy42IDE4LjggMy42IDE2LjQgNC4yIDE0LjMgNS4zIDEyLjcgNi44IDExLjUgOC42IDEwLjggMTAuNSAxMC41IDEyLjQgMTAuOCAxNC4zIDExLjUgMTUuOSAxMi41IDE3LjIgMTMuNyAxOC4yIDE1LjAgMTguOCAxNi40IDE5LjAgMTcuNiAxOC45IDE4LjcgMTguNSBNMC45IDQuMSAtMi4yIDAuNiAtNi4wIC0yLjAgLTEwLjIgLTMuNiAtMTQuNSAtNC4xIC0xOC43IC0zLjYgLTIyLjYgLTIuMiAtMjYuMCAwLjEgLTI4LjcgMy4wIC0zMC41IDYuNCAtMzEuNSAxMC4wIC0zMS42IDEzLjcgLTMwLjkgMTcuMiAtMjkuNCAyMC4zIC0yNy4yIDIyLjggLTI0LjYgMjQuOCAtMjEuNyAyNi4wIC0xOC43IDI2LjUgLTE1LjggMjYuMyAtMTMuMSAyNS40IC0xMC43IDIzLjkgLTguOSAyMi4wIC03LjYgMTkuOCAtNi45IDE3LjQgLTYuOSAxNS4xIC03LjMgMTIuOSAtOC4yIDEwLjkgLTkuNiA5LjQgLTExLjEgOC4yIC0xMi45IDcuNSAtMTQuNiA3LjMgLTE2LjIgNy41IC0xNy43IDguMSAtMTguOSA4LjkgLTE5LjcgMTAuMCAtMjAuMiAxMS4xIC0yMC40IDEyLjMiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZiIgc3Ryb2tlLXdpZHRoPSI5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiLz48L3N2Zz4="></a>
  <a href="https://github.com/blackrowan-studio/claude-account-switcher/actions"><img alt="Build" src="https://img.shields.io/github/actions/workflow/status/blackrowan-studio/claude-account-switcher/build.yml?branch=main&label=build&style=flat-square&labelColor=16171b&color=3a3b42&logo=data:image/svg%2bxml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9Ii0zNyAtMzcgNzMgNzMiPjxwYXRoIGQ9Ik0wLjkgNC4xIDUuNSAzLjEgOS42IDEuMSAxMy4xIC0xLjcgMTUuNyAtNS4yIDE3LjQgLTkuMSAxOC4xIC0xMy4yIDE3LjggLTE3LjMgMTYuNiAtMjEuMCAxNC42IC0yNC4zIDEyLjAgLTI3LjAgOC45IC0yOC45IDUuNSAtMzAuMCAyLjAgLTMwLjIgLTEuMyAtMjkuNyAtNC4yIC0yOC40IC02LjggLTI2LjUgLTguNyAtMjQuMSAtOS45IC0yMS41IC0xMC41IC0xOC43IC0xMC40IC0xNS45IC05LjcgLTEzLjQgLTguNCAtMTEuMiAtNi43IC05LjQgLTQuNyAtOC4yIC0yLjYgLTcuNSAtMC40IC03LjMgMS42IC03LjcgMy40IC04LjQgNC44IC05LjYgNS45IC0xMS4wIDYuNSAtMTIuNSA2LjggLTE0LjAgNi42IC0xNS41IDYuMSAtMTYuNyA1LjQgLTE3LjggNC41IC0xOC41IE0wLjkgNC4xIC0wLjUgOC41IC0wLjkgMTMuMSAtMC4xIDE3LjUgMS42IDIxLjUgNC4xIDI0LjkgNy4zIDI3LjYgMTAuOSAyOS40IDE0LjggMzAuMiAxOC43IDMwLjIgMjIuMyAyOS4yIDI1LjUgMjcuNSAyOC4xIDI1LjEgMzAuMSAyMi4yIDMxLjMgMTkuMSAzMS42IDE1LjggMzEuMiAxMi43IDMwLjIgOS45IDI4LjUgNy40IDI2LjMgNS41IDIzLjkgNC4zIDIxLjMgMy42IDE4LjggMy42IDE2LjQgNC4yIDE0LjMgNS4zIDEyLjcgNi44IDExLjUgOC42IDEwLjggMTAuNSAxMC41IDEyLjQgMTAuOCAxNC4zIDExLjUgMTUuOSAxMi41IDE3LjIgMTMuNyAxOC4yIDE1LjAgMTguOCAxNi40IDE5LjAgMTcuNiAxOC45IDE4LjcgMTguNSBNMC45IDQuMSAtMi4yIDAuNiAtNi4wIC0yLjAgLTEwLjIgLTMuNiAtMTQuNSAtNC4xIC0xOC43IC0zLjYgLTIyLjYgLTIuMiAtMjYuMCAwLjEgLTI4LjcgMy4wIC0zMC41IDYuNCAtMzEuNSAxMC4wIC0zMS42IDEzLjcgLTMwLjkgMTcuMiAtMjkuNCAyMC4zIC0yNy4yIDIyLjggLTI0LjYgMjQuOCAtMjEuNyAyNi4wIC0xOC43IDI2LjUgLTE1LjggMjYuMyAtMTMuMSAyNS40IC0xMC43IDIzLjkgLTguOSAyMi4wIC03LjYgMTkuOCAtNi45IDE3LjQgLTYuOSAxNS4xIC03LjMgMTIuOSAtOC4yIDEwLjkgLTkuNiA5LjQgLTExLjEgOC4yIC0xMi45IDcuNSAtMTQuNiA3LjMgLTE2LjIgNy41IC0xNy43IDguMSAtMTguOSA4LjkgLTE5LjcgMTAuMCAtMjAuMiAxMS4xIC0yMC40IDEyLjMiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZiIgc3Ryb2tlLXdpZHRoPSI5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiLz48L3N2Zz4="></a>
  <img alt="Windows 10 and 11" src="https://img.shields.io/badge/Windows-10%20%7C%2011-3a3b42?style=flat-square&labelColor=16171b&color=3a3b42&logo=data:image/svg%2bxml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9Ii0zNyAtMzcgNzMgNzMiPjxwYXRoIGQ9Ik0wLjkgNC4xIDUuNSAzLjEgOS42IDEuMSAxMy4xIC0xLjcgMTUuNyAtNS4yIDE3LjQgLTkuMSAxOC4xIC0xMy4yIDE3LjggLTE3LjMgMTYuNiAtMjEuMCAxNC42IC0yNC4zIDEyLjAgLTI3LjAgOC45IC0yOC45IDUuNSAtMzAuMCAyLjAgLTMwLjIgLTEuMyAtMjkuNyAtNC4yIC0yOC40IC02LjggLTI2LjUgLTguNyAtMjQuMSAtOS45IC0yMS41IC0xMC41IC0xOC43IC0xMC40IC0xNS45IC05LjcgLTEzLjQgLTguNCAtMTEuMiAtNi43IC05LjQgLTQuNyAtOC4yIC0yLjYgLTcuNSAtMC40IC03LjMgMS42IC03LjcgMy40IC04LjQgNC44IC05LjYgNS45IC0xMS4wIDYuNSAtMTIuNSA2LjggLTE0LjAgNi42IC0xNS41IDYuMSAtMTYuNyA1LjQgLTE3LjggNC41IC0xOC41IE0wLjkgNC4xIC0wLjUgOC41IC0wLjkgMTMuMSAtMC4xIDE3LjUgMS42IDIxLjUgNC4xIDI0LjkgNy4zIDI3LjYgMTAuOSAyOS40IDE0LjggMzAuMiAxOC43IDMwLjIgMjIuMyAyOS4yIDI1LjUgMjcuNSAyOC4xIDI1LjEgMzAuMSAyMi4yIDMxLjMgMTkuMSAzMS42IDE1LjggMzEuMiAxMi43IDMwLjIgOS45IDI4LjUgNy40IDI2LjMgNS41IDIzLjkgNC4zIDIxLjMgMy42IDE4LjggMy42IDE2LjQgNC4yIDE0LjMgNS4zIDEyLjcgNi44IDExLjUgOC42IDEwLjggMTAuNSAxMC41IDEyLjQgMTAuOCAxNC4zIDExLjUgMTUuOSAxMi41IDE3LjIgMTMuNyAxOC4yIDE1LjAgMTguOCAxNi40IDE5LjAgMTcuNiAxOC45IDE4LjcgMTguNSBNMC45IDQuMSAtMi4yIDAuNiAtNi4wIC0yLjAgLTEwLjIgLTMuNiAtMTQuNSAtNC4xIC0xOC43IC0zLjYgLTIyLjYgLTIuMiAtMjYuMCAwLjEgLTI4LjcgMy4wIC0zMC41IDYuNCAtMzEuNSAxMC4wIC0zMS42IDEzLjcgLTMwLjkgMTcuMiAtMjkuNCAyMC4zIC0yNy4yIDIyLjggLTI0LjYgMjQuOCAtMjEuNyAyNi4wIC0xOC43IDI2LjUgLTE1LjggMjYuMyAtMTMuMSAyNS40IC0xMC43IDIzLjkgLTguOSAyMi4wIC03LjYgMTkuOCAtNi45IDE3LjQgLTYuOSAxNS4xIC03LjMgMTIuOSAtOC4yIDEwLjkgLTkuNiA5LjQgLTExLjEgOC4yIC0xMi45IDcuNSAtMTQuNiA3LjMgLTE2LjIgNy41IC0xNy43IDguMSAtMTguOSA4LjkgLTE5LjcgMTAuMCAtMjAuMiAxMS4xIC0yMC40IDEyLjMiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZiIgc3Ryb2tlLXdpZHRoPSI5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiLz48L3N2Zz4=">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-3a3b42?style=flat-square&labelColor=16171b&color=3a3b42&logo=data:image/svg%2bxml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9Ii0zNyAtMzcgNzMgNzMiPjxwYXRoIGQ9Ik0wLjkgNC4xIDUuNSAzLjEgOS42IDEuMSAxMy4xIC0xLjcgMTUuNyAtNS4yIDE3LjQgLTkuMSAxOC4xIC0xMy4yIDE3LjggLTE3LjMgMTYuNiAtMjEuMCAxNC42IC0yNC4zIDEyLjAgLTI3LjAgOC45IC0yOC45IDUuNSAtMzAuMCAyLjAgLTMwLjIgLTEuMyAtMjkuNyAtNC4yIC0yOC40IC02LjggLTI2LjUgLTguNyAtMjQuMSAtOS45IC0yMS41IC0xMC41IC0xOC43IC0xMC40IC0xNS45IC05LjcgLTEzLjQgLTguNCAtMTEuMiAtNi43IC05LjQgLTQuNyAtOC4yIC0yLjYgLTcuNSAtMC40IC03LjMgMS42IC03LjcgMy40IC04LjQgNC44IC05LjYgNS45IC0xMS4wIDYuNSAtMTIuNSA2LjggLTE0LjAgNi42IC0xNS41IDYuMSAtMTYuNyA1LjQgLTE3LjggNC41IC0xOC41IE0wLjkgNC4xIC0wLjUgOC41IC0wLjkgMTMuMSAtMC4xIDE3LjUgMS42IDIxLjUgNC4xIDI0LjkgNy4zIDI3LjYgMTAuOSAyOS40IDE0LjggMzAuMiAxOC43IDMwLjIgMjIuMyAyOS4yIDI1LjUgMjcuNSAyOC4xIDI1LjEgMzAuMSAyMi4yIDMxLjMgMTkuMSAzMS42IDE1LjggMzEuMiAxMi43IDMwLjIgOS45IDI4LjUgNy40IDI2LjMgNS41IDIzLjkgNC4zIDIxLjMgMy42IDE4LjggMy42IDE2LjQgNC4yIDE0LjMgNS4zIDEyLjcgNi44IDExLjUgOC42IDEwLjggMTAuNSAxMC41IDEyLjQgMTAuOCAxNC4zIDExLjUgMTUuOSAxMi41IDE3LjIgMTMuNyAxOC4yIDE1LjAgMTguOCAxNi40IDE5LjAgMTcuNiAxOC45IDE4LjcgMTguNSBNMC45IDQuMSAtMi4yIDAuNiAtNi4wIC0yLjAgLTEwLjIgLTMuNiAtMTQuNSAtNC4xIC0xOC43IC0zLjYgLTIyLjYgLTIuMiAtMjYuMCAwLjEgLTI4LjcgMy4wIC0zMC41IDYuNCAtMzEuNSAxMC4wIC0zMS42IDEzLjcgLTMwLjkgMTcuMiAtMjkuNCAyMC4zIC0yNy4yIDIyLjggLTI0LjYgMjQuOCAtMjEuNyAyNi4wIC0xOC43IDI2LjUgLTE1LjggMjYuMyAtMTMuMSAyNS40IC0xMC43IDIzLjkgLTguOSAyMi4wIC03LjYgMTkuOCAtNi45IDE3LjQgLTYuOSAxNS4xIC03LjMgMTIuOSAtOC4yIDEwLjkgLTkuNiA5LjQgLTExLjEgOC4yIC0xMi45IDcuNSAtMTQuNiA3LjMgLTE2LjIgNy41IC0xNy43IDguMSAtMTguOSA4LjkgLTE5LjcgMTAuMCAtMjAuMiAxMS4xIC0yMC40IDEyLjMiIGZpbGw9Im5vbmUiIHN0cm9rZT0iI2ZmZiIgc3Ryb2tlLXdpZHRoPSI5IiBzdHJva2UtbGluZWNhcD0icm91bmQiIHN0cm9rZS1saW5lam9pbj0icm91bmQiLz48L3N2Zz4="></a>
</p>

<p align="center">
  <a href="https://github.com/blackrowan-studio/claude-account-switcher/releases/latest"><b>Download for Windows</b></a> &nbsp;·&nbsp;
  <a href="docs/OVERVIEW.md">Guide</a> &nbsp;·&nbsp;
  <a href="CHANGELOG.md">What's new</a> &nbsp;·&nbsp;
  <a href="https://github.com/blackrowan-studio/claude-account-switcher/issues/new/choose">Report a problem</a>
</p>

> This is a free community tool. It is NOT made or supported by Anthropic.

**Who it's for:** anyone with more than one Claude account on one Windows PC, such as a work account and a personal one. At a firm, it keeps company work, connectors and files on the work account, and personal use separate, without signing out and back in.

<p align="center"><img src="docs/images/celtic/divider.svg" alt="" width="420"></p>

The Claude desktop app holds one signed-in account at a time. Moving between a work and a personal account normally means signing out and back in, approving things again, and risking work or connectors landing on the wrong account. Claude Account Switcher keeps a saved copy of each account's sign-in on your PC and swaps them for you.

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> Download and install

**Needs:** Windows 10 or 11, and the Claude desktop app from [claude.ai/download](https://claude.ai/download), signed in to one of your accounts.

1. **[Download the latest release](https://github.com/blackrowan-studio/claude-account-switcher/releases/latest)** — the file is called ``ClaudeSwitcher-Setup-<version>.exe``.
2. Open Claude and make sure it's signed in to one of your accounts.
3. Run the setup file (Windows will show two safety prompts — [see below](#windows-will-warn-you-twice--thats-normal)). Name the account Claude is signed in to now (e.g. **Work**) and your other account(s) (e.g. **Personal**), then click through.

That's it — no zip files, no scripts to run, no admin rights. You get:

- The switcher's icon (two curved arrows) by the clock (look under the **^** arrow) with a colored letter badge for the open account (**W**, **P**, …). Right-click it to switch.
- **Ctrl+Alt+F8** to switch to your next account (on laptops where F8 is a media key, add **Fn**).
- A **"Now on …"** pop-up after every switch.
- **Claude (Work)** and **Claude (Personal)** shortcuts on your desktop and in the Start menu.
- The tray icon starts by itself when you sign in to Windows.

<p>
  <img src="docs/images/tray-icon.png" alt="The Windows tray: Claude Wake's mic on the left, the switcher's curved arrows with a blue W badge" height="60">
  &nbsp;&nbsp;
  <img src="docs/images/tray-menu.png" alt="Right-click menu of the switcher's tray icon: switch accounts, web, settings, backups and more" height="300">
</p>

*Left: the switcher's icon in the tray, with the badge for the open account. Right: its right-click menu.*

<img src="docs/images/switching-popup.png" alt="Windows pop-up from Claude Switcher: Switching to Work..." width="370">

*Press Ctrl+Alt+F8 and a pop-up tells you which account it's switching to.*

**First switch to a new account:** Claude closes and reopens signed out. Sign in once — from then on it's saved.

### Windows will warn you twice — that's normal

Claude Account Switcher is new and free, so it isn't code-signed (signing certificates cost hundreds of dollars a year), and not many people have downloaded it yet. Microsoft Defender SmartScreen warns about any file like that. **The warnings don't mean anything was found wrong with the file** — only that Windows hasn't seen it often. You'll usually see two prompts:

**1. While downloading, in Microsoft Edge:** *"`ClaudeSwitcher-Setup-<version>.exe` isn't commonly downloaded. Make sure you trust `ClaudeSwitcher-Setup-<version>.exe` before you open it."*
In Edge's Downloads panel, point at the file, click **…** (More actions) → **Keep** → **Show more** → **Keep anyway**. Other browsers often download it without asking.

<img src="docs/images/edge-download-warning.png" alt="Edge: ClaudeSwitcher-Setup-1.4.exe isn't commonly downloaded" width="328">

**2. When you run it:** *"Windows protected your PC."*
Click **More info** → **Run anyway**.

These warnings fade as more people download each release. Each new version is a new file, so they can come back for a while after a release. Updates installed from inside the app usually don't show them, because the app downloads and checks the file itself.

**Want to check it's safe yourself?** All the source is in this repository. Paste it into any AI assistant (or have someone you trust read it) and ask what it does. Every installer on the Releases page is built from this source by GitHub itself — see [the build workflow](.github/workflows/build.yml) and each release's build log.

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> What it does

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

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> Important

- Always switch with the tray icon, the hotkey or the shortcuts. **Don't use "Log out" inside Claude** — that signs out whichever account is open.
- Switching closes Claude. A Claude Code session running in the app stops (you're warned first). Cowork tasks keep running in the cloud but can't use this PC until you switch back to that account.
- Check your organization's rules before adding a personal account on a work-managed PC.

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> Security and privacy

- It never sees your password or reads your sign-in token. It only moves Claude's own data folder on your PC, so saved sign-ins keep the Windows protection Claude gives them.
- Nothing about you or your accounts is sent anywhere. The only network call is the daily update check to GitHub, which you can turn off.
- Updates are installed only if they match the SHA-256 digest GitHub publishes, and every installer is built from this source by GitHub Actions.
- Parked accounts stay signed in until their session expires, and there are more saved copies than with one account. Details: [Security](docs/OVERVIEW.md#security).

To report a security problem privately, see [SECURITY.md](SECURITY.md).

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> For IT and firms

- **Per user, no admin rights.** Installs to `%LOCALAPPDATA%\ClaudeSwitcher`; deploy in the user's context, after Claude is installed and signed in.
- **Silent install:** `ClaudeSwitcher-Setup-<version>.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART` (the accounts are named Work and Personal).
- **Network:** GitHub once a day for update checks, which you can turn off. Nothing else.
- **Intune** settings, detection rule, silent uninstall and everything it touches: [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md)

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> Uninstall

Start menu → **Claude Switcher** → **Uninstall Claude Switcher** (or Windows Settings → Apps). Claude stays signed in to whichever account is open. Your other saved accounts and backups are kept in `%LOCALAPPDATA%\ClaudeSwitcher` — reinstall and they come back, or delete that folder yourself.

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> FAQ

**Is it safe to use on a work PC?** It runs as your Windows user, needs no admin rights and never sees your passwords. Check your company's policy on personal accounts first; [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md) lists everything it touches.

**Does it sign me out of anything?** No. Each account stays signed in on your PC until its session expires.

**Why does Windows warn when I install it?** The installer isn't code-signed. See [Windows will warn you twice](#windows-will-warn-you-twice--thats-normal).

**What if a Claude update breaks switching?** The switcher only moves Claude's own data folder, so most Claude updates don't affect it. If one does, [report it](https://github.com/blackrowan-studio/claude-account-switcher/issues/new/choose) and keep using Claude normally in the meantime.

**Is it made by Anthropic?** No. It's a free community tool by Blackrowan Studio.

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> Tested with

| | |
|---|---|
| Windows 11 | Tested, December 2026 |
| Windows 10 | Should work; not tested yet |
| Claude desktop app | Claude for Windows 18.57950.2, December 2026 |

If you run it somewhere else, [tell us how it went](CONTRIBUTING.md).

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> Problems? Report them in two clicks

1. If you can, turn on **Detailed logging** first (tray → **Settings** → **Detailed logging (for bug reports)**) and make the problem happen again. It adds extra detail to the log; turn it off afterwards.
2. Right-click the tray icon → **Report a problem…** and choose:
   - **Email it**: opens an email to **blackrowan.studio@gmail.com** with the address, subject and a short form filled in. With classic Outlook the report is already attached. With anything else (new Outlook, Gmail in a browser) a folder window opens with the report selected, so you drag it into the email. Windows doesn't let other apps attach files in new Outlook.
   - **Open on GitHub**: opens the issue form, with the report ready to drag in.
   - **Just save the file**: puts it on your Desktop.

<img src="docs/images/report-problem.png" alt="The Report a problem window: Email it, Open on GitHub, or Just save the file" width="480">

**What's in the report:** one text file with the switcher's version, your Windows version, its status and settings, and its recent log. It never includes passwords or sign-ins, and your Windows user name, PC name and email addresses are blanked out. Web addresses are cut to just the site name, since a full link can hold private pages or sign-in codes. Open it and read it before you send it if you like.

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> Works well with

**[Claude Wake](https://github.com/blackrowan-studio/claude-wake)** — say "Hey Claude" to open Claude in voice mode, and "Hey switch" to switch accounts hands-free.

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> How it was built

Claude Account Switcher is real, shipped software built with AI, with a person in charge of every decision.

- **Who did what.** Noel Mabry wrote the requirements and the build specs, made every design and release decision, and tested each build on a real Windows PC with two Claude accounts. Claude, Anthropic's AI assistant, wrote most of the code and documentation from those specs.
- **Decisions that came from testing:**
  - A voice command heard twice once started two switches at once and failed with "Access is denied". The fix was a switch cooldown, and leaving Claude's throwaway cache folders behind instead of moving them.
  - Moving from a shared network drive to public GitHub releases, the original per-PC signing key was replaced with GitHub's SHA-256 digest check, so anyone can update safely.
  - The switcher got its own icon instead of Claude's logo, so it doesn't look like an official Anthropic product.
  - Bug reports cut web addresses down to the site name, after a test report showed private company links in the link-routing log.
- **How each release ships.** Every change is built by GitHub Actions from this source, test-installed on Windows, and recorded in the [changelog](CHANGELOG.md) with what it fixes and why.

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> Support

Claude Account Switcher is free, and always will be. If it's useful to you, you can help keep it maintained by **[sponsoring the project on GitHub](https://github.com/sponsors/TheRealBlackrowan)**. Thank you!

<p align="center"><img src="docs/images/celtic/divider.svg" alt="" width="420"></p>

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> About

Claude Account Switcher was designed and directed by **Noel Mabry** and built with AI assistance (developed in collaboration with Claude). All design, feature and release decisions are the author's.

"Claude" and "Anthropic" are trademarks of Anthropic, PBC. This project isn't affiliated with or endorsed by Anthropic.

## <img src="docs/images/celtic/mark.svg" alt="" width="20" height="20"> License

[MIT](LICENSE) — free to use, copy, modify and share.

<p align="center">
  <a href="https://github.com/blackrowan-studio"><img src="docs/images/celtic/blackrowan.png" alt="Blackrowan Studio" width="56"></a><br>
  <sub>A <a href="https://github.com/blackrowan-studio">Blackrowan Studio</a> project · Free and open source · Not made or supported by Anthropic</sub>
</p>
