# Security policy

Claude Account Switcher is a free community tool by Blackrowan Studio. It is not made or supported by Anthropic.

## Supported versions

Only the latest release on the [Releases page](https://github.com/blackrowan-studio/claude-account-switcher/releases) gets fixes. The switcher checks for updates once a day unless you turn that off, so please update before reporting.

## Reporting a security problem

Please report security problems privately, not in a public issue:

1. Go to the repository's **Security** tab.
2. Click **Report a vulnerability** and describe what you found and how to reproduce it.

You'll get a reply as soon as possible. This is a one-person project, so please allow a few days. Once a fix is released, the report can be made public with credit to you if you'd like.

Please never include passwords, sign-in codes, or files from your Claude or switcher folders.

## How the switcher protects your accounts

- **It never sees your password** and never reads your sign-in token. It only moves Claude's own data folder on your PC, so saved sign-ins keep the Windows (DPAPI) protection Claude gives them.
- **Nothing about you is sent anywhere.** The only network call is the daily update check to GitHub, which you can turn off.
- **Checked updates.** Updates are downloaded only from this repository's Releases page over HTTPS and installed only if they match the SHA-256 digest GitHub publishes for that file.
- **Built in public.** Every installer is built from this repository's source by GitHub Actions. Each release links to its build log.
- **No admin rights.** It installs and runs as your Windows user only.

The full details, including what's different from not using the switcher, are in the guide: [Security](docs/OVERVIEW.md#security). What it stores and what it connects to is listed in [docs/DEPLOYMENT.md](docs/DEPLOYMENT.md#what-it-touches).
