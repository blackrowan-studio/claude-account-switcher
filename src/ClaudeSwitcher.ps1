<#
.SYNOPSIS
    Claude Account Switcher - switch the Claude desktop app (Windows) between saved accounts
    (e.g. Work / Personal) on ONE Windows user account, without signing out and back in.

.DESCRIPTION
    The Claude desktop app keeps one signed-in account at a time, and everything that makes up that
    sign-in lives in one data folder. This tool keeps a saved copy of the account-specific part of that
    folder for each account and swaps them in and out:

        %LOCALAPPDATA%\Claude-Data\<app id>\        <- the account Claude sees right now
        %LOCALAPPDATA%\ClaudeSwitcher\profiles\<name> <- your other accounts, parked

    Safety rules it follows on every switch:
      * Closes Claude first and confirms every Claude process has exited.
      * Checks that NO file it is about to move is in use. If any is, it stops before moving anything.
      * Moves items one by one (instant renames on the same drive) and records each move. If any move
        fails, it puts everything back the way it was.
      * Never deletes account data. Shared, account-independent files (the Cowork VM image) stay in place.

    Not made or supported by Anthropic. A Claude update that changes how the app stores data could stop it
    working; the worst case is signing in again by hand.

.EXAMPLE
    .\ClaudeSwitcher.ps1                      # diagnose: show what it detects, change nothing
    .\ClaudeSwitcher.ps1 -Install             # one-time setup (asks for account names)
    .\ClaudeSwitcher.ps1 -Switch Personal     # switch accounts
    .\ClaudeSwitcher.ps1 -Tray                # tray icon with a switch menu
    .\ClaudeSwitcher.ps1 -AddProfile Client2  # add another account
    .\ClaudeSwitcher.ps1 -Uninstall           # remove shortcuts and tray (keeps saved accounts)
    .\ClaudeSwitcher.ps1 -Web -Page connectors # open claude.ai in the browser set for the current account
    .\ClaudeSwitcher.ps1 -ListBrowsers        # show detected Chrome/Edge profiles and assignments
    .\ClaudeSwitcher.ps1 -Backup Personal     # back up a saved (not active) account now
    .\ClaudeSwitcher.ps1 -CheckUpdate         # check GitHub for a newer version
    .\ClaudeSwitcher.ps1 -LinkRouter on       # send Claude's links to each account's browser (also: off, status)

.NOTES
    Version 1.5. Changes per version are in CHANGELOG.md (installed as RELEASE-NOTES.txt).
    Requires Windows 10/11 and Windows PowerShell 5.1 (powershell.exe).
    Settings live in %LOCALAPPDATA%\ClaudeSwitcher\config.json (tray menu > Settings > Edit settings file).
    Source, releases and issues: https://github.com/blackrowan-studio/claude-account-switcher
    Free community tool under the MIT license. It is NOT made or supported by Anthropic.
#>
[CmdletBinding(DefaultParameterSetName = 'Diagnose')]
param(
    [Parameter(ParameterSetName = 'Switch', Mandatory)] [string]   $Switch,
    [Parameter(ParameterSetName = 'Tray')]               [switch]   $Tray,
    [Parameter(ParameterSetName = 'Install')]            [switch]   $Install,
    [Parameter(ParameterSetName = 'Install')]            [string]   $CurrentProfile,
    [Parameter(ParameterSetName = 'Install')]            [string[]] $OtherProfiles,
    [Parameter(ParameterSetName = 'Install')]            [switch]   $NoStartup,
    [Parameter(ParameterSetName = 'Install')]            [switch]   $NoDesktopShortcuts,
    [Parameter(ParameterSetName = 'Install')]
    [Parameter(ParameterSetName = 'Uninstall')]          [switch]   $FromInstaller,   # run by the setup program: no console prompts, errors as pop-ups
    [Parameter(ParameterSetName = 'Add', Mandatory)]     [string]   $AddProfile,
    [Parameter(ParameterSetName = 'Uninstall')]          [switch]   $Uninstall,
    [Parameter(ParameterSetName = 'Uninstall')]
    [Parameter(ParameterSetName = 'Switch')]             [switch]   $Force,
    [Parameter(ParameterSetName = 'Diagnose')]           [switch]   $Diagnose,
    [Parameter(ParameterSetName = 'Web', Mandatory)]     [switch]   $Web,
    [Parameter(ParameterSetName = 'Web')]                [ValidateSet('home', 'connectors')] [string] $Page = 'home',
    [Parameter(ParameterSetName = 'Web')]                [string]   $WebProfile,
    [Parameter(ParameterSetName = 'ListBrowsers', Mandatory)] [switch] $ListBrowsers,
    [Parameter(ParameterSetName = 'Backup', Mandatory)]  [string]   $Backup,
    [Parameter(ParameterSetName = 'Backup')]             [switch]   $IfDue,
    [Parameter(ParameterSetName = 'CheckUpdate', Mandatory)] [switch] $CheckUpdate,
    [Parameter(ParameterSetName = 'LinkRouter', Mandatory)] [ValidateSet('on', 'off', 'status')] [string] $LinkRouter
)

$ErrorActionPreference = 'Stop'
$AppVersion = '1.5'

# ---- Locations ------------------------------------------------------------------------------
$InstallDir   = Join-Path $env:LOCALAPPDATA 'ClaudeSwitcher'
$ProfilesRoot = Join-Path $InstallDir 'profiles'      # same drive as Claude's data = instant moves
$ConfigFile   = Join-Path $InstallDir 'config.json'
$IconFile     = Join-Path $InstallDir 'claude-switcher.ico'   # the switcher's own icon, installed by setup
$OldIconFile  = Join-Path $InstallDir 'claude.ico'            # 1.3 and earlier copied the Claude app's icon here
$LogFile      = Join-Path $InstallDir 'switcher.log'
$InstalledPs1 = Join-Path $InstallDir 'ClaudeSwitcher.ps1'
$StartMenuDir = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Claude Switcher'
$MarkerName   = '.claude-switcher-profile'

$BackupsRoot  = Join-Path $InstallDir 'backups'

# Top-level items in Claude's data folder that are the same for every account and stay in place.
# vm_bundles = the Cowork VM image; Windows' CoworkVMService keeps it open even with Claude closed.
# More can be added with the ExtraSharedItems setting (see Get-SharedItemNames).
$BuiltInShared = @('vm_bundles')

# Browser cache folders: thousands of throwaway files. Skipped by the in-use check (they still move),
# left out of backups, and emptied by "Free up space".
$CacheItems   = @('Cache', 'Code Cache', 'GPUCache', 'DawnCache', 'DawnGraphiteCache', 'DawnWebGPUCache', 'GrShaderCache', 'ShaderCache')
# Folders the in-use check skips wherever they appear (they still move). Service Worker\CacheStorage and
# ScriptCache are the embedded pages' offline caches - throwaway, but thousands of small files.
$ScanSkipDirs = $CacheItems + @('CacheStorage', 'ScriptCache')
# Also left out of backups: large program files Claude downloads again by itself.
$BackupSkip   = $CacheItems + @('claude-code', 'claude-code-vm', 'Crashpad', 'sentry')

# Default settings. Each can be overridden in config.json.
$DefaultSettings = [ordered]@{
    Hotkey             = 'Ctrl+Alt+F8'   # switch to the next account; '' turns it off
    BusyMinutes        = 2              # warn before switching while a Claude Code session is running; 0 = never warn
    GraceSeconds       = 2              # wait this long for Claude to close politely before force-stopping it
    BackupKeep         = 3              # backups kept per account; 0 turns backups off
    BackupEveryHours   = 24             # at most one automatic backup per account in this many hours
    OpenWebAfterSwitch = $false         # also open claude.ai in the account's browser after each switch
    ExtraSharedItems   = @()            # extra top-level items both accounts share (advanced - see README)
    UpdateSource       = ''             # '' = check GitHub releases once a day; 'off' = no update checks
    SwitchCooldownSeconds = 10          # ignore a repeated switch request this soon after a switch (e.g. a double voice command)
    DetailedLogging    = $false         # extra detail in switcher.log for bug reports (tray > Settings)
    LinkRouter         = $false         # send links from Claude to the current account's browser (turn on from the tray menu)
    EverydayBrowser    = ''             # how other links are opened (filled in when link routing is turned on)
    EverydayProgId     = ''             # Windows' name for that browser, used to send you back to it in Settings
}
# Where new versions are published: the Releases page of the GitHub repository. Updates are downloaded
# over HTTPS and checked against the SHA-256 digest GitHub computes for every release file.
$GitHubRepo        = 'blackrowan-studio/claude-account-switcher'
$SupportEmail      = 'blackrowan.studio@gmail.com'   # Report a problem > Email it
$ReleasesPage      = "https://github.com/$GitHubRepo/releases"
$IssuesPage        = "https://github.com/$GitHubRepo/issues"
$SetupAssetPattern = '^ClaudeSwitcher-Setup-[0-9.]+\.exe$'
$LastSwitchFile    = Join-Path $InstallDir 'last-switch.txt'

$WebPages = @{ home = 'https://claude.ai/new'; connectors = 'https://claude.ai/customize/connectors' }
# ---------------------------------------------------------------------------------------------

function Write-Log([string]$msg) {
    if (-not (Test-Path $InstallDir)) { New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null }
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $msg" | Add-Content -Path $LogFile
    Write-Verbose $msg
}

function Write-Detail([string]$msg) {
    # Extra lines for bug reports, only when tray > Settings > Detailed logging is on.
    try { if (Get-Setting 'DetailedLogging') { Write-Log "  [detail] $msg" } } catch {}
}

# ---- Detecting Claude -----------------------------------------------------------------------
function Get-ClaudeInstall {
    # MSIX package (the installer from claude.ai/download)
    $pkg = Get-AppxPackage -Name 'Claude' -ErrorAction SilentlyContinue |
           Where-Object { $_.PackageFamilyName -like 'Claude_*' } | Select-Object -First 1
    if ($pkg) {
        $appId = @((Get-AppxPackageManifest -Package $pkg).Package.Applications.Application.Id)[0]
        # Newer builds keep user data in %LOCALAPPDATA%\Claude-Data\<family name> and leave a
        # '.user-data-left.*' note in older locations. Use the first candidate that isn't such a stub.
        $candidates = @(
            (Join-Path $env:LOCALAPPDATA "Claude-Data\$($pkg.PackageFamilyName.ToLower())"),
            (Join-Path $env:LOCALAPPDATA "Packages\$($pkg.PackageFamilyName)\LocalCache\Roaming\Claude"),
            (Join-Path $env:APPDATA 'Claude')
        )
        $dataDir = $candidates | Where-Object {
            (Test-Path $_) -and -not (Get-ChildItem $_ -Force -Filter '.user-data-left.*' -ErrorAction SilentlyContinue)
        } | Select-Object -First 1
        if (-not $dataDir) { $dataDir = $candidates[0] }
        return [pscustomobject]@{
            Type        = 'MSIX'
            ExeRoot     = $pkg.InstallLocation
            ProcMatch   = '*\WindowsApps\Claude_*'      # any version, incl. one mid-update
            FamilyLower = $pkg.PackageFamilyName.ToLower()
            LaunchUri   = "shell:AppsFolder\$($pkg.PackageFamilyName)!$appId"
            DataDir     = $dataDir
            Version     = $pkg.Version
        }
    }
    # Older (non-MSIX) installer
    $sq = Join-Path $env:LOCALAPPDATA 'AnthropicClaude'
    if (Test-Path (Join-Path $sq 'claude.exe')) {
        return [pscustomobject]@{
            Type        = 'Classic'
            ExeRoot     = $sq
            ProcMatch   = "$sq\*"
            FamilyLower = $null
            LaunchUri   = (Join-Path $sq 'claude.exe')
            DataDir     = (Join-Path $env:APPDATA 'Claude')
            Version     = 'n/a'
        }
    }
    throw "Couldn't find the Claude desktop app. Install it from claude.ai/download, open it and sign in, then try again."
}

function Get-ActiveProfile($inst) {
    $m = Join-Path $inst.DataDir $MarkerName
    if (Test-Path $m) { return (Get-Content $m -Raw).Trim() }
    return $null
}

function Get-ParkedPath([string]$name) { Join-Path $ProfilesRoot $name }

function Get-ClaudeProcesses($inst) {
    # The desktop app's processes, plus the Claude Code sessions it runs from its own data folder
    # (<data>\claude-code\<version>\...\claude.exe). A Claude Code CLI installed elsewhere is never touched.
    $codeRoot = Join-Path $inst.DataDir 'claude-code\*'
    Get-Process -ErrorAction SilentlyContinue | Where-Object {
        try { $_.Path -and ($_.Path -like $inst.ProcMatch -or $_.Path -like $codeRoot) } catch { $false }
    }
}

function Get-CodeSessionProcesses($inst) {
    # Claude Code sessions running inside the desktop app. These run on this PC and stop when Claude closes.
    $codeRoot = Join-Path $inst.DataDir 'claude-code\*'
    @(Get-Process -ErrorAction SilentlyContinue | Where-Object { try { $_.Path -and $_.Path -like $codeRoot } catch { $false } })
}

function Find-ClaudeExe($inst) {
    try {
        Get-ChildItem $inst.ExeRoot -Recurse -Filter 'claude.exe' -ErrorAction SilentlyContinue |
            Sort-Object { $_.FullName.Length } | Select-Object -First 1
    } catch { $null }
}

# ---- Account list (config) ------------------------------------------------------------------
function Test-ProfileName([string]$name) {
    if ($name -notmatch '^[A-Za-z0-9][A-Za-z0-9 ._-]{0,29}$') {
        throw "'$name' isn't a valid account name. Use letters, numbers, spaces, dots, dashes or underscores (max 30 characters, must start with a letter or number)."
    }
}

# ---- Config file: account list + settings ---------------------------------------------------
function Get-Config {
    # Everything in config.json as an ordered dictionary (unknown keys are kept as-is).
    $h = [ordered]@{}
    if (Test-Path $ConfigFile) {
        try {
            $o = Get-Content $ConfigFile -Raw | ConvertFrom-Json
            if ($o) { foreach ($p in $o.PSObject.Properties) { $h[$p.Name] = $p.Value } }
        } catch { Write-Log "config.json couldn't be read ($($_.Exception.Message)) - using defaults" }
    }
    return $h
}

function Save-Config($h) {
    if (-not (Test-Path $InstallDir)) { New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null }
    # (Version is only written by Invoke-UpgradeSteps, so a new version can tell what it upgraded from.)
    [pscustomobject]$h | ConvertTo-Json -Depth 6 | Set-Content -Path $ConfigFile -Encoding UTF8
}

function Get-Setting([string]$name) {
    $c = Get-Config
    if ($c.Contains($name) -and $null -ne $c[$name]) { return $c[$name] }
    return $DefaultSettings[$name]
}

function Set-Setting([string]$name, $value) {
    $c = Get-Config
    $c[$name] = $value
    Save-Config $c
}

function Initialize-Settings {
    # Write any missing settings (with their defaults) into config.json so they're easy to find and edit.
    $c = Get-Config
    $changed = $false
    foreach ($k in $DefaultSettings.Keys) { if (-not $c.Contains($k)) { $c[$k] = $DefaultSettings[$k]; $changed = $true } }
    if ($changed) { Save-Config $c }
}

function Get-ProfileNames {
    $cfg = Get-Config
    if ($cfg.Contains('Profiles') -and $cfg['Profiles']) { return @($cfg['Profiles']) }
    # No config yet (older install): work it out from what's on disk.
    $names = New-Object System.Collections.ArrayList
    try { $a = Get-ActiveProfile (Get-ClaudeInstall); if ($a) { [void]$names.Add($a) } } catch {}
    Get-ChildItem $ProfilesRoot -Directory -ErrorAction SilentlyContinue | Where-Object Name -notlike '_*' |
        ForEach-Object { if ($names -notcontains $_.Name) { [void]$names.Add($_.Name) } }
    if ($names.Count -lt 2) { foreach ($d in 'Work', 'Personal') { if ($names -notcontains $d) { [void]$names.Add($d) } } }
    return @($names)
}

function Save-ProfileNames([string[]]$names) { Set-Setting 'Profiles' @($names) }

function Get-SharedItemNames($inst) {
    # Items that stay in Claude's data folder on every switch: built-ins, the ExtraSharedItems setting,
    # the app's own package folder, and our marker file.
    $extra = @(Get-Setting 'ExtraSharedItems' | Where-Object { $_ -and ($_ -is [string]) -and $_ -notmatch '[\\/:*?"<>|]' })
    @($BuiltInShared) + $extra + @($inst.FamilyLower, $MarkerName) | Where-Object { $_ }
}

# ---- Closing Claude -------------------------------------------------------------------------
function Stop-Claude($inst) {
    $procs = @(Get-ClaudeProcesses $inst)
    if (-not $procs) { return }
    Write-Log "Closing Claude ($($procs.Count) processes)"
    foreach ($p in $procs) { try { [void]$p.CloseMainWindow() } catch {} }
    # Claude minimizes to the tray instead of quitting, so the polite close rarely ends it.
    # Give it a short grace period, then force-stop.
    $deadline = (Get-Date).AddSeconds([double](Get-Setting 'GraceSeconds'))
    while ((Get-ClaudeProcesses $inst) -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 250 }
    # Force-stop stragglers, up to 5 rounds (helper processes can exit slowly or respawn once).
    # Poll after each round instead of a fixed sleep, so we move on as soon as they're gone.
    for ($round = 1; $round -le 5; $round++) {
        $left = @(Get-ClaudeProcesses $inst)
        if (-not $left) { break }
        Write-Log "Force-stopping $($left.Count) remaining processes (round $round): $(($left | ForEach-Object { "$($_.Name)[$($_.Id)]" }) -join ', ')"
        $left | Stop-Process -Force -ErrorAction SilentlyContinue
        $until = (Get-Date).AddSeconds(3)
        while ((Get-ClaudeProcesses $inst) -and (Get-Date) -lt $until) { Start-Sleep -Milliseconds 200 }
    }
    $left = @(Get-ClaudeProcesses $inst)
    if ($left) {
        Write-Log "Still running after force-stop: $(($left | ForEach-Object { "$($_.Name)[$($_.Id)] $($_.Path)" }) -join '; ')"
        throw "Claude did not fully close - nothing was changed.`n`nStill running: $(($left | ForEach-Object Name | Sort-Object -Unique) -join ', ')`n`nWait a few seconds and try again."
    }
}

function Start-Claude($inst) {
    if ($inst.Type -eq 'MSIX') { Start-Process explorer.exe -ArgumentList $inst.LaunchUri }
    else { Start-Process $inst.LaunchUri }
}

# ---- Moving data safely ---------------------------------------------------------------------
function Get-SwapItems([string]$dir, $inst) {
    $keep = @(Get-SharedItemNames $inst)
    @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue | Where-Object { $keep -notcontains $_.Name })
}

function Find-LockedFile($items) {
    # First file another program has open (so it can't be moved), or $null.
    # Cache folders are skipped to keep this fast - at ANY depth, not just the top level (v1.3): the
    # Cowork preview's own caches under Partitions\<name>\ held ~4,400 files and made the check take
    # up to 25s. Skipped folders still move, and a failed move is undone like any other.
    foreach ($it in $items) {
        if (-not $it.PSIsContainer) {
            try { $fs = [IO.File]::Open($it.FullName, 'Open', 'Read', 'None'); $fs.Close() } catch { return $it.FullName }
            continue
        }
        if ($ScanSkipDirs -contains $it.Name) { continue }
        $stack = New-Object System.Collections.Stack
        $stack.Push($it.FullName)
        while ($stack.Count) {
            $dir = $stack.Pop()
            $entries = @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue)
            foreach ($e in $entries) {
                if ($e.PSIsContainer) {
                    # Skip cache folders and links/junctions (a link moves as the link itself).
                    if ($ScanSkipDirs -contains $e.Name) { continue }
                    if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                    $stack.Push($e.FullName)
                } else {
                    try { $fs = [IO.File]::Open($e.FullName, 'Open', 'Read', 'None'); $fs.Close() } catch { return $e.FullName }
                }
            }
        }
    }
    return $null
}

function Move-One([string]$from, [string]$to, [bool]$isDir) {
    # A plain rename on the same drive: instant, all-or-nothing per item, never merges into an existing folder.
    if (Test-Path -LiteralPath $to) { throw "Destination already exists: $to" }
    if ($isDir) { [IO.Directory]::Move($from, $to) } else { [IO.File]::Move($from, $to) }
}

function Move-Items($items, [string]$destDir, [System.Collections.ArrayList]$journal) {
    if (-not (Test-Path -LiteralPath $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }
    foreach ($it in $items) {
        $to = Join-Path $destDir $it.Name
        Move-One $it.FullName $to $it.PSIsContainer
        [void]$journal.Add([pscustomobject]@{ From = $it.FullName; To = $to; IsDir = $it.PSIsContainer })
    }
}

function Undo-Journal([System.Collections.ArrayList]$journal) {
    $failed = @()
    for ($i = $journal.Count - 1; $i -ge 0; $i--) {
        $j = $journal[$i]
        try { Move-One $j.To $j.From $j.IsDir } catch { $failed += $j.To }
    }
    return $failed
}

function Enter-SwitchLock([int]$timeoutMs) {
    # One switch / backup / restore / cleanup at a time, across all switcher processes.
    # Returns the held mutex, or $null if another one is busy. Caller releases it.
    $m = New-Object System.Threading.Mutex($false, 'Local\ClaudeSwitcher-Switch')
    try { $got = $m.WaitOne($timeoutMs) } catch [System.Threading.AbandonedMutexException] { $got = $true }  # previous holder crashed
    if ($got) { return $m }
    $m.Dispose()
    return $null
}

function Show-Message {
    # A message box that always opens on top. Pop-ups from the tray icon have no window of their own,
    # so a plain MessageBox can open BEHIND other windows; an invisible always-on-top owner prevents that.
    param([string]$Text, [string]$Buttons = 'OK', [string]$Icon = 'None', [string]$Default = 'Button1')
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $owner = New-Object System.Windows.Forms.Form
    $owner.TopMost = $true; $owner.ShowInTaskbar = $false; $owner.FormBorderStyle = 'None'
    $owner.StartPosition = 'Manual'; $owner.Size = New-Object System.Drawing.Size(1, 1)
    $owner.Location = New-Object System.Drawing.Point(-32000, -32000); $owner.Opacity = 0
    try {
        $owner.Show(); $owner.Activate()
        return [System.Windows.Forms.MessageBox]::Show($owner, $Text, 'Claude Switcher', $Buttons, $Icon, $Default)
    } finally { $owner.Close(); $owner.Dispose() }
}

# ---- Pre-switch checks ----------------------------------------------------------------------
function Confirm-SwitchWhileBusy($inst, [string]$current, [string]$target) {
    # Returns $true to go ahead. Asks only when a Claude Code session is running in the desktop app:
    # those run on this PC and stop when Claude closes. Cowork tasks run in the cloud and keep going;
    # they only lose this PC (files, built-in browser, computer use) until you switch back.
    if ($Force) { return $true }
    if ([double](Get-Setting 'BusyMinutes') -le 0) { return $true }   # warning turned off
    $code = @(Get-CodeSessionProcesses $inst)
    if (-not $code) { return $true }
    Add-Type -AssemblyName System.Windows.Forms
    $answer = Show-Message -Buttons YesNo -Icon Warning -Default Button2 -Text (
        "A Claude Code session is running in Claude on '$current'.`n`nSwitching closes Claude, which stops that session. (Cowork tasks are different: they keep running in the cloud and only lose access to this PC until you switch back.)`n`nSwitch to '$target' anyway?")
    if ($answer -eq 'Yes') { Write-Log "Claude Code session running ($($code.Count) processes) - switching anyway"; return $true }
    Write-Log "Switch to '$target' cancelled - a Claude Code session was running"
    return $false
}

function Test-DataLayout($inst, [string]$targetPark) {
    # Sanity checks on where Claude keeps its data. Returns a list of problems (empty = OK).
    $problems = @()
    if (-not (Test-Path -LiteralPath $inst.DataDir)) { $problems += "Claude's data folder is missing: $($inst.DataDir)" }
    else {
        if (Get-ChildItem -LiteralPath $inst.DataDir -Force -Filter '.user-data-left.*' -ErrorAction SilentlyContinue) {
            $problems += "Claude left a note saying it moved its data away from $($inst.DataDir)"
        }
        foreach ($must in 'Local State', 'Preferences') {
            if (-not (Test-Path -LiteralPath (Join-Path $inst.DataDir $must))) { $problems += "Expected '$must' in $($inst.DataDir) - not there" }
        }
        if (-not (Test-Path -LiteralPath (Join-Path $inst.DataDir $MarkerName))) { $problems += 'The account marker file is missing from the data folder' }
    }
    if ($targetPark -and (Test-Path -LiteralPath $targetPark)) {
        $items = @(Get-ChildItem -LiteralPath $targetPark -Force | Where-Object Name -ne $MarkerName)
        if ($items.Count -and -not (Test-Path -LiteralPath (Join-Path $targetPark 'Local State'))) {
            $problems += "The saved account at $targetPark doesn't look like Claude data (no 'Local State')"
        }
    }
    return $problems
}

function Assert-SafeAfterUpdate($inst, [string]$targetPark) {
    # When Claude's version changed since the last switch, check the data layout before moving anything.
    $now  = "$($inst.Version)"
    $last = Get-Setting 'LastClaudeVersion'
    if ($last -and $last -ne $now) {
        $problems = @(Test-DataLayout $inst $targetPark)
        if ($problems) {
            Write-Log "Claude updated $last -> $now and the data layout check FAILED: $($problems -join ' | ')"
            throw "Claude was updated ($last -> $now) and its data doesn't look the way the switcher expects, so the switch was stopped. Nothing was changed.`n`n$($problems -join "`n")`n`nCheck for a newer switcher, or report it with the log at $IssuesPage`n`nLog: $LogFile"
        }
        Write-Log "Claude updated $last -> $now - data layout check passed"
    }
    if ($last -ne $now) { Set-Setting 'LastClaudeVersion' $now }
}

# ---- Switching ------------------------------------------------------------------------------
function Get-SwitchCooldownLeft {
    # Seconds left before another switch is allowed (0 = go ahead). A repeated request right after a
    # switch - a double voice command, a double-click - would otherwise close the Claude that just opened
    # while it still holds its files, which is what caused 'Access is denied' errors (1.4).
    $cd = 0.0
    try { $cd = [double](Get-Setting 'SwitchCooldownSeconds') } catch {}
    if ($cd -le 0 -or -not (Test-Path -LiteralPath $LastSwitchFile)) { return 0 }
    try { $t = [datetime]::Parse((Get-Content -LiteralPath $LastSwitchFile -Raw).Trim(), $null, [Globalization.DateTimeStyles]::RoundtripKind) } catch { return 0 }
    $left = $cd - ((Get-Date) - $t).TotalSeconds
    if ($left -gt 0) { return [int][math]::Ceiling($left) }
    return 0
}

function Set-SwitchStamp {
    try { Set-Content -LiteralPath $LastSwitchFile -Value (Get-Date).ToString('o') -NoNewline } catch {}
}

function Remove-CacheFolders([string]$dir) {
    # Browser caches aren't moved between accounts (1.4): Claude rebuilds them, and a cache file a closing
    # helper process still holds could make the whole switch fail. They're deleted where possible; anything
    # Windows won't let go of yet just stays and is reused as cache. Never touches account data.
    foreach ($c in $CacheItems) {
        $d = Join-Path $dir $c
        if (Test-Path -LiteralPath $d) { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue }
    }
}

$script:SwitchSkipped = $false

function Switch-ClaudeProfile([string]$target) {
    Test-ProfileName $target
    $script:SwitchSkipped = $false
    $mutex = Enter-SwitchLock 5000
    if (-not $mutex) { throw 'A switch or backup is already in progress. Give it a few seconds.' }
    $switched = $false
    try {
        $wait = Get-SwitchCooldownLeft
        if ($wait -gt 0 -and -not $Force) {
            Write-Log "Switch to '$target' ignored - another switch finished moments ago (cooldown, ${wait}s left)"
            $script:SwitchSkipped = $true
            return
        }
        $inst    = Get-ClaudeInstall
        $current = Get-ActiveProfile $inst
        if (-not $current) {
            throw "Claude Switcher isn't set up yet. Run the Claude Switcher setup program first."
        }
        if ($current -eq $target) { Write-Log "Already on '$target' - opening Claude"; Start-Claude $inst; return }

        $parkCurrent = Get-ParkedPath $current
        $targetPark  = Get-ParkedPath $target
        if ((Test-Path $parkCurrent) -and (Get-ChildItem $parkCurrent -Force | Where-Object { $_.Name -ne $MarkerName -and $CacheItems -notcontains $_.Name })) {
            throw "Can't save '$current': $parkCurrent already has files in it. Nothing was changed."
        }

        Assert-SafeAfterUpdate $inst $targetPark
        if (-not (Confirm-SwitchWhileBusy $inst $current $target)) { return }

        Stop-Claude $inst
        Write-Log "Switching '$current' -> '$target'"
        Write-Detail "Claude $($inst.Type) $($inst.Version); data folder $($inst.DataDir); items in it: $(@(Get-ChildItem $inst.DataDir -Force -ErrorAction SilentlyContinue).Count); target saved copy exists: $(Test-Path $targetPark)"

        # Caches stay behind (1.4): deleted where possible, never moved.
        Remove-CacheFolders $inst.DataDir
        if (Test-Path $targetPark) { Remove-CacheFolders $targetPark }
        $outgoing = @(Get-SwapItems $inst.DataDir $inst | Where-Object { $CacheItems -notcontains $_.Name })
        $incoming = @(if (Test-Path $targetPark) { Get-SwapItems $targetPark $inst | Where-Object { $CacheItems -notcontains $_.Name } })

        # 1) Pre-flight: stop if anything is still in use. Nothing has moved yet.
        $scanStart = Get-Date
        $locked = Find-LockedFile (@($outgoing) + @($incoming))
        Write-Log ("In-use check took {0:N1}s" -f ((Get-Date) - $scanStart).TotalSeconds)
        if ($locked) {
            Write-Log "Cancelled before moving anything - file in use: $locked"
            Start-Claude $inst
            throw "Switch cancelled - nothing was changed.`n`nThis file is still in use by another program:`n$locked`n`nClaude has been reopened on '$current'."
        }

        # 2) Move the current account out and the target in, recording every move.
        $journal = New-Object System.Collections.ArrayList
        try {
            Move-Items $outgoing $parkCurrent $journal
            Set-Content -Path (Join-Path $parkCurrent $MarkerName) -Value $current -NoNewline
            if ($incoming.Count) {
                Move-Items $incoming $inst.DataDir $journal
            } else {
                Write-Log "No saved '$target' account yet - Claude will open signed out"
            }
            Set-Content -Path (Join-Path $inst.DataDir $MarkerName) -Value $target -NoNewline
        } catch {
            $err = $_.Exception.Message
            Write-Log "Swap failed: $err - undoing $($journal.Count) moves"
            $failed = Undo-Journal $journal
            Set-Content -Path (Join-Path $inst.DataDir $MarkerName) -Value $current -NoNewline
            Remove-Item (Join-Path $parkCurrent $MarkerName) -Force -ErrorAction SilentlyContinue
            if ($failed) {
                Write-Log "UNDO INCOMPLETE - still parked: $($failed -join '; ')"
                throw "Switch failed and some items could not be moved back:`n$($failed -join "`n")`n`nClaude was NOT reopened. See the log: $LogFile"
            }
            Write-Log 'Undone cleanly'
            Start-Claude $inst
            throw "Switch failed and was fully undone - you're still on '$current'.`n`n$err"
        }

        # 3) The target's parking folder is now empty apart from its marker (and any leftover cache) - remove it.
        if (Test-Path $targetPark) {
            if (-not (Get-ChildItem $targetPark -Force | Where-Object { $_.Name -ne $MarkerName -and $CacheItems -notcontains $_.Name })) {
                Remove-Item $targetPark -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
        Start-Claude $inst
        Set-SwitchStamp
        Write-Log "Now on '$target'"
        $switched = $true
    } finally {
        $mutex.ReleaseMutex(); $mutex.Dispose()
    }
    if ($switched) {
        # After the lock is released: back up the account just parked (in the background, if due)
        # and open the web for the new account if that setting is on.
        if ([int](Get-Setting 'BackupKeep') -gt 0 -and (Test-Path $InstalledPs1)) {
            try {
                Start-Process (Get-PsExe) -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$InstalledPs1`" -Backup `"$current`" -IfDue"
            } catch { Write-Log "Couldn't start the background backup: $($_.Exception.Message)" }
        }
        if (Get-Setting 'OpenWebAfterSwitch') {
            try { Open-ClaudeWeb $target 'home' } catch { Write-Log "Open web after switch skipped: $($_.Exception.Message)" }
        }
    }
}

# ---- Web browser per account ----------------------------------------------------------------
# The desktop app always sends web pages (connector sign-ins etc.) to the Windows default browser,
# whatever Claude account that browser is signed into. These let each account open claude.ai in a chosen
# browser + browser profile instead, so connectors get added to the right account.
$Browsers = @(
    [pscustomobject]@{ Key = 'edge';   Name = 'Edge';   Exe = 'msedge.exe'
        UserData = Join-Path $env:LOCALAPPDATA 'Microsoft\Edge\User Data'
        Fallback = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") },
    [pscustomobject]@{ Key = 'chrome'; Name = 'Chrome'; Exe = 'chrome.exe'
        UserData = Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data'
        Fallback = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe", "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe", "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe") }
)

function Get-BrowserExe($b) {
    foreach ($hive in 'HKCU', 'HKLM') {
        $p = (Get-ItemProperty "Registry::$hive\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\$($b.Exe)" -ErrorAction SilentlyContinue).'(default)'
        if ($p) { $p = $p.Trim('"'); if (Test-Path -LiteralPath $p) { return $p } }
    }
    foreach ($p in $b.Fallback) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }
    return $null
}

function Get-DictValue($d, [string]$key) {
    if ($d -is [System.Collections.Generic.IDictionary[string, object]] -and $d.ContainsKey($key)) { return $d[$key] }
    return $null
}

function Read-BrowserLocalState([string]$path) {
    # The browser keeps 'Local State' open while running; open it with full sharing so reading never blocks it.
    # JavaScriptSerializer (case-sensitive) instead of ConvertFrom-Json, which fails on keys that differ only by case.
    $fs = [IO.File]::Open($path, 'Open', 'Read', 'ReadWrite, Delete')
    try { $text = (New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)).ReadToEnd() } finally { $fs.Close() }
    Add-Type -AssemblyName System.Web.Extensions
    $ser = New-Object System.Web.Script.Serialization.JavaScriptSerializer
    $ser.MaxJsonLength = [int]::MaxValue
    return $ser.DeserializeObject($text)
}

function Get-BrowserProfiles {
    foreach ($b in $Browsers) {
        if (-not (Get-BrowserExe $b)) { continue }
        $ls = Join-Path $b.UserData 'Local State'
        if (-not (Test-Path -LiteralPath $ls)) { continue }
        try { $state = Read-BrowserLocalState $ls } catch { Write-Log "Couldn't read $($b.Name) profiles: $($_.Exception.Message)"; continue }
        $cache = Get-DictValue (Get-DictValue $state 'profile') 'info_cache'
        if (-not $cache) { continue }
        foreach ($dir in @($cache.Keys)) {
            if (-not (Test-Path -LiteralPath (Join-Path $b.UserData $dir))) { continue }
            $info  = $cache[$dir]
            $name  = Get-DictValue $info 'name'
            $email = Get-DictValue $info 'user_name'
            if (-not $name) { $name = $dir }
            [pscustomobject]@{
                Browser = $b.Key; BrowserName = $b.Name; Dir = $dir; Name = $name; Email = $email
                Label   = "$($b.Name) - $name$(if ($email) { " ($email)" })"
            }
        }
    }
}

function Get-WebMap {
    $h = @{}
    $w = Get-Setting 'WebBrowsers'
    if (-not $w) {
        # One-time import from the pre-1.1 add-on's own file, if present.
        $legacy = Join-Path $InstallDir 'web-browsers.json'
        if (Test-Path $legacy) { try { $w = Get-Content $legacy -Raw | ConvertFrom-Json } catch {} }
    }
    if ($w) { foreach ($p in $w.PSObject.Properties) { $h[$p.Name] = $p.Value } }
    return $h
}

function Set-WebChoice([string]$account, $choice) {
    $h = Get-WebMap
    $h[$account] = [pscustomobject]@{ Browser = $choice.Browser; Dir = $choice.Dir; Label = $choice.Label }
    Set-Setting 'WebBrowsers' ([pscustomobject]$h)
    Write-Log "Web browser for '$account' set to $($choice.Label) [$($choice.Browser) / $($choice.Dir)]"
    try { Sync-LinkRouter } catch { Write-Log "Link router not updated: $($_.Exception.Message)" }
}

function Open-ClaudeWeb([string]$account, [string]$page = 'home') {
    if (-not $account) { $account = Get-ActiveProfile (Get-ClaudeInstall) }
    if (-not $account) { throw "Claude Switcher isn't set up yet. Run the Claude Switcher setup program first." }
    $c = (Get-WebMap)[$account]
    if (-not $c) {
        throw "No web browser is set for '$account' yet.`n`nRight-click the Claude Switcher tray icon > Web browser for $account, and pick one."
    }
    $b = $Browsers | Where-Object Key -eq $c.Browser | Select-Object -First 1
    $exe = if ($b) { Get-BrowserExe $b }
    if (-not $exe) { throw "Can't find $($c.Browser) on this PC. Pick another browser for '$account' from the tray menu." }
    # A --profile-directory that doesn't exist makes the browser quietly create a new, empty profile - check first.
    if (-not (Test-Path -LiteralPath (Join-Path $b.UserData $c.Dir))) {
        throw "The browser profile set for '$account' ($($c.Label)) no longer exists. Pick it again from the tray menu."
    }
    $url = $WebPages[$page]
    Write-Log "Opening $url for '$account' in $($c.Label)"
    Start-Process -FilePath $exe -ArgumentList @("--profile-directory=`"$($c.Dir)`"", $url)
}

function Show-Browsers {
    Write-Host "`nBrowser profiles found:"
    $found = @(Get-BrowserProfiles)
    if ($found) { $found | Format-Table BrowserName, Name, Email, Dir -AutoSize | Out-String | Write-Host }
    else { Write-Host '  (none - is Chrome or Edge installed and opened at least once?)' }
    Write-Host 'Assignments:'
    $map = Get-WebMap
    foreach ($p in (Get-ProfileNames)) {
        $c = $map[$p]
        Write-Host ("  {0,-12} -> {1}" -f $p, $(if ($c) { "$($c.Label)  [$($c.Dir)]" } else { '(not set)' }))
    }
    Write-Host ("  Open web after switching: {0}" -f $(if (Get-Setting 'OpenWebAfterSwitch') { 'on' } else { 'off' }))
    Write-Host ("  Link routing:             {0}" -f (Get-LinkRouterStatusText))
}

# ---- Link router (1.2) ----------------------------------------------------------------------
# Claude's Connect buttons hand the sign-in page to the Windows default browser. Windows doesn't let
# programs change the default browser (the UserChoice Protection Driver, UCPD.sys, blocks writes to the
# http/https UserChoice keys), so instead a tiny "browser" - ClaudeLinkRouter.exe - is set as the default
# ONCE, by the user, in Windows Settings. For each link it reads route.txt and the current-account marker:
#   * opened by the Claude app, or a claude.ai / claude.com / anthropic.com link
#       -> the browser + profile chosen for the account Claude is on now
#   * anything else -> the browser that was the default before ("everyday" browser), exactly as before
# It is compiled on this PC from the C# source below (no download), so there's nothing extra to ship.
$RouterDir      = Join-Path $InstallDir 'router'
$RouterExe      = Join-Path $RouterDir 'ClaudeLinkRouter.exe'
$RouterVerFile  = Join-Path $RouterDir 'version.txt'
$RouteFile      = Join-Path $InstallDir 'route.txt'
$RouterVersion  = '2'                                # raise when $RouterSource or the build changes, so it's rebuilt
$RouterProgId   = 'ClaudeSwitcherURL'
$RouterAppKey   = 'ClaudeSwitcherRouter'
$RouterAppName  = 'Claude Switcher Link Router'
$UrlAssocRoot   = 'HKCU:\Software\Microsoft\Windows\Shell\Associations\UrlAssociations\https'

# C# 5 only (Windows PowerShell 5.1 compiles with the .NET Framework compiler): no $"..", no ?. etc.
$RouterSource = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

// Shown by Windows as the app's name (Settings > Default apps, "Open with", Task Manager).
[assembly: System.Reflection.AssemblyTitle("Claude Switcher Link Router")]
[assembly: System.Reflection.AssemblyProduct("Claude Switcher Link Router")]
[assembly: System.Reflection.AssemblyDescription("Opens links from the Claude desktop app in the browser set for the Claude account in use.")]
[assembly: System.Reflection.AssemblyVersion("1.2.0.0")]
[assembly: System.Reflection.AssemblyFileVersion("1.2.0.0")]

public static class ClaudeLinkRouter
{
    [StructLayout(LayoutKind.Sequential)]
    struct PBI { public IntPtr ExitStatus; public IntPtr PebBaseAddress; public IntPtr AffinityMask; public IntPtr BasePriority; public IntPtr UniqueProcessId; public IntPtr InheritedFromUniqueProcessId; }

    [DllImport("ntdll.dll")] static extern int NtQueryInformationProcess(IntPtr h, int cls, ref PBI pbi, int len, out int retLen);
    [DllImport("kernel32.dll")] static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", CharSet = CharSet.Unicode)] static extern bool QueryFullProcessImageNameW(IntPtr h, int flags, StringBuilder sb, ref int size);

    const uint QueryLimited = 0x1000;   // PROCESS_QUERY_LIMITED_INFORMATION
    static readonly string[] ClaudePaths = { "\\windowsapps\\claude_", "\\anthropicclaude\\", "\\claude-data\\" };
    static readonly string[] ClaudeHosts = { "claude.ai", "claude.com", "anthropic.com" };
    static string logFile;

    [STAThread]
    public static int Main(string[] args)
    {
        string url = args.Length > 0 ? args[0].Trim() : "";
        string baseDir = Path.GetDirectoryName(Path.GetDirectoryName(System.Reflection.Assembly.GetExecutingAssembly().Location));
        logFile = Path.Combine(baseDir, "router.log");
        try
        {
            Dictionary<string, string> cfg; Dictionary<string, string[]> accounts;
            ReadRoute(Path.Combine(baseDir, "route.txt"), out cfg, out accounts);
            bool on = Get(cfg, "mode") == "on";
            string active = null;
            string marker = Get(cfg, "marker");
            if (marker != null && File.Exists(marker)) active = File.ReadAllText(marker).Trim();
            string[] acct = (active != null && accounts.ContainsKey(active)) ? accounts[active] : null;
            string chain;
            bool fromClaude = LaunchedByClaude(out chain);
            bool claudeLink = IsClaudeLink(url);
            string everyday = Get(cfg, "everyday");

            if (on && acct != null && url.Length > 0 && (fromClaude || claudeLink))
            {
                Launch(acct[0], "--profile-directory=" + Q(acct[1]) + " " + Q(url));
                Log("-> " + active + " (" + Path.GetFileName(acct[0]) + " / " + acct[1] + ")  " + (fromClaude ? "from Claude" : "claude link") + "  " + Short(url) + chain);
            }
            else if (everyday != null)
            {
                LaunchTemplate(everyday, url);
                string why = !on ? "routing off" : (fromClaude || claudeLink) ? "no browser set for '" + active + "'" : "not from Claude";
                Log("-> everyday browser (" + why + ")  " + Short(url) + chain);
            }
            else if (acct != null)
            {
                Launch(acct[0], "--profile-directory=" + Q(acct[1]) + (url.Length > 0 ? " " + Q(url) : ""));
                Log("-> " + active + " (no everyday browser set)  " + Short(url) + chain);
            }
            else
            {
                LastResort(url);
                Log("-> Edge (nothing configured)  " + Short(url) + chain);
            }
        }
        catch (Exception ex)
        {
            Log("ERROR " + ex.Message + "  " + Short(url));
            try { LastResort(url); } catch { }
        }
        return 0;
    }

    static void ReadRoute(string path, out Dictionary<string, string> cfg, out Dictionary<string, string[]> accounts)
    {
        cfg = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        accounts = new Dictionary<string, string[]>(StringComparer.OrdinalIgnoreCase);
        if (!File.Exists(path)) return;
        foreach (string raw in File.ReadAllLines(path))
        {
            string line = raw.Trim();
            if (line.Length == 0 || line.StartsWith("#")) continue;
            int eq = line.IndexOf('=');
            if (eq <= 0) continue;
            string k = line.Substring(0, eq).Trim(), v = line.Substring(eq + 1).Trim();
            if (k.Equals("account", StringComparison.OrdinalIgnoreCase))
            {
                string[] p = v.Split('|');
                if (p.Length == 3 && File.Exists(p[1])) accounts[p[0]] = new string[] { p[1], p[2] };
            }
            else cfg[k] = v;
        }
    }

    static string Get(Dictionary<string, string> d, string k) { string v; return (d.TryGetValue(k, out v) && v.Length > 0) ? v : null; }

    static string Q(string s) { return "\"" + s.Replace("\"", "%22") + "\""; }

    static string Short(string u) { return u.Length > 120 ? u.Substring(0, 120) + "..." : u; }

    static bool IsClaudeLink(string url)
    {
        Uri u;
        if (!Uri.TryCreate(url, UriKind.Absolute, out u)) return false;
        string h = u.Host.ToLowerInvariant();
        foreach (string c in ClaudeHosts) if (h == c || h.EndsWith("." + c)) return true;
        return false;
    }

    static bool LaunchedByClaude(out string chain)
    {
        // Walks up to 4 parent processes. Claude's own Connect/open-link calls start us directly.
        StringBuilder sb = new StringBuilder();
        int pid = Process.GetCurrentProcess().Id;
        for (int i = 0; i < 4; i++)
        {
            int ppid = ParentOf(pid);
            if (ppid <= 4) break;
            string p = PathOf(ppid);
            sb.Append("  <- ").Append(p != null ? Path.GetFileName(p) : "pid " + ppid);
            if (p != null)
            {
                string low = p.ToLowerInvariant();
                foreach (string c in ClaudePaths) if (low.Contains(c)) { chain = sb.ToString(); return true; }
            }
            pid = ppid;
        }
        chain = sb.ToString();
        return false;
    }

    static int ParentOf(int pid)
    {
        IntPtr h = OpenProcess(QueryLimited, false, pid);
        if (h == IntPtr.Zero) return -1;
        try
        {
            PBI pbi = new PBI(); int ret;
            if (NtQueryInformationProcess(h, 0, ref pbi, Marshal.SizeOf(typeof(PBI)), out ret) != 0) return -1;
            return pbi.InheritedFromUniqueProcessId.ToInt32();
        }
        finally { CloseHandle(h); }
    }

    static string PathOf(int pid)
    {
        IntPtr h = OpenProcess(QueryLimited, false, pid);
        if (h == IntPtr.Zero) return null;
        try
        {
            StringBuilder sb = new StringBuilder(1024); int size = sb.Capacity;
            return QueryFullProcessImageNameW(h, 0, sb, ref size) ? sb.ToString() : null;
        }
        finally { CloseHandle(h); }
    }

    static void Launch(string exe, string args)
    {
        ProcessStartInfo psi = new ProcessStartInfo(exe, args);
        psi.UseShellExecute = false;
        Process.Start(psi);
    }

    static void LaunchTemplate(string t, string url)
    {
        // A Windows "open" command such as:  "C:\...\chrome.exe" --single-argument %1
        t = t.Trim();
        string exe, rest;
        if (t.StartsWith("\"")) { int e = t.IndexOf('"', 1); exe = t.Substring(1, e - 1); rest = t.Substring(e + 1).Trim(); }
        else { int s = t.IndexOf(' '); exe = s < 0 ? t : t.Substring(0, s); rest = s < 0 ? "" : t.Substring(s + 1).Trim(); }
        rest = rest.Replace("%*", "").Replace("%L", "%1").Replace("%l", "%1");
        if (url.Length == 0) rest = rest.Replace("--single-argument %1", "").Replace("\"%1\"", "").Replace("%1", "");
        else if (rest.Contains("\"%1\"")) rest = rest.Replace("\"%1\"", Q(url));
        else if (rest.Contains("--single-argument %1")) rest = rest.Replace("%1", url);   // takes the rest of the line as-is
        else if (rest.Contains("%1")) rest = rest.Replace("%1", Q(url));
        else rest = (rest + " " + Q(url));
        Launch(exe, rest.Trim());
    }

    static void LastResort(string url)
    {
        // Never hand the link back to Windows - that would just start this router again.
        ProcessStartInfo psi = new ProcessStartInfo("msedge.exe", url.Length > 0 ? Q(url) : "");
        psi.UseShellExecute = true;   // finds msedge.exe through App Paths
        Process.Start(psi);
    }

    static void Log(string msg)
    {
        try
        {
            FileInfo f = new FileInfo(logFile);
            if (f.Exists && f.Length > 256 * 1024) { File.Copy(logFile, logFile + ".old", true); File.Delete(logFile); }
            File.AppendAllText(logFile, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  " + msg + Environment.NewLine);
        }
        catch { }
    }
}
'@

function Set-RegDefault([string]$path, [string]$value) {
    # (Test-Path first: New-Item -Force on an existing registry key wipes it.)
    if (-not (Test-Path -LiteralPath $path)) { New-Item -Path $path -Force | Out-Null }
    Set-Item -LiteralPath $path -Value $value
}

function Set-RegValue([string]$path, [string]$name, [string]$value) {
    if (-not (Test-Path -LiteralPath $path)) { New-Item -Path $path -Force | Out-Null }
    New-ItemProperty -LiteralPath $path -Name $name -Value $value -PropertyType String -Force | Out-Null
}

function Send-AssocChanged {
    # Tells Explorer and Settings that link handlers changed, so the router shows up right away.
    try {
        if (-not ('ClaudeSwitcher.ShellNotify' -as [type])) {
            Add-Type -Namespace ClaudeSwitcher -Name ShellNotify -MemberDefinition '[DllImport("shell32.dll")] public static extern void SHChangeNotify(int e, uint f, IntPtr a, IntPtr b);'
        }
        [ClaudeSwitcher.ShellNotify]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)   # SHCNE_ASSOCCHANGED
    } catch { Write-Log "SHChangeNotify failed: $($_.Exception.Message)" }
}

function Get-DefaultUrlProgId {
    # Reading the user's default browser is allowed; only writing it is blocked.
    foreach ($k in 'UserChoiceLatest', 'UserChoice') {
        $key = Join-Path $UrlAssocRoot $k
        $v = (Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue).ProgId
        if (-not $v) { $v = (Get-ItemProperty -LiteralPath (Join-Path $key 'ProgId') -ErrorAction SilentlyContinue).ProgId }
        if ($v) { return "$v" }
    }
    return $null
}

function Get-ProgIdCommand([string]$progId) {
    foreach ($root in 'HKCU:\Software\Classes', 'HKLM:\Software\Classes') {
        $v = (Get-ItemProperty -LiteralPath "$root\$progId\shell\open\command" -ErrorAction SilentlyContinue).'(default)'
        if ($v) { return "$v" }
    }
    return $null
}

function Get-DefaultAppsUri([string]$progId) {
    # Settings > Default apps, opened on the app that handles https with this ProgId (falls back to the page itself).
    if ($progId) {
        foreach ($h in @(@{ Root = 'HKCU:'; Param = 'registeredAppUser' }, @{ Root = 'HKLM:'; Param = 'registeredAppMachine' })) {
            $ra = Get-Item -LiteralPath "$($h.Root)\Software\RegisteredApplications" -ErrorAction SilentlyContinue
            if (-not $ra) { continue }
            foreach ($name in $ra.GetValueNames()) {
                $cap = $ra.GetValue($name)
                if (-not $cap) { continue }
                $https = (Get-ItemProperty -LiteralPath "$($h.Root)\$cap\URLAssociations" -ErrorAction SilentlyContinue).https
                if ($https -eq $progId) { return "ms-settings:defaultapps?$($h.Param)=$([uri]::EscapeDataString($name))" }
            }
        }
    }
    return 'ms-settings:defaultapps'
}

function Test-LinkRouterIsDefault { (Get-DefaultUrlProgId) -eq $RouterProgId }

function Build-LinkRouter {
    # Compiled in a separate, hidden PowerShell so this process never holds the .exe open.
    New-Item -ItemType Directory -Path $RouterDir -Force | Out-Null
    $cs  = Join-Path $RouterDir 'ClaudeLinkRouter.cs'
    $new = Join-Path $RouterDir 'ClaudeLinkRouter.new.exe'
    $err = Join-Path $RouterDir 'build-error.txt'
    [IO.File]::WriteAllText($cs, $RouterSource, (New-Object Text.UTF8Encoding($false)))
    foreach ($f in $new, $err) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
    $q = { param($s) $s -replace "'", "''" }
    # First try with the Claude icon built into the .exe (csc /win32icon); if that fails for any reason,
    # build without it - the icon is only cosmetic.
    $ico = if (Test-Path -LiteralPath $IconFile) { & $q $IconFile } else { '' }
    $cmd = "`$cs='$(& $q $cs)'; `$out='$(& $q $new)'; `$ico='$ico'; `$err='$(& $q $err)'; " +
           "try { if (-not `$ico) { throw 'no icon' }; " +
           "`$cp = New-Object System.CodeDom.Compiler.CompilerParameters; `$cp.GenerateExecutable = `$true; `$cp.OutputAssembly = `$out; " +
           "[void]`$cp.ReferencedAssemblies.Add('System.dll'); `$cp.CompilerOptions = '/target:winexe /win32icon:`"' + `$ico + '`"'; " +
           "Add-Type -Path `$cs -CompilerParameters `$cp -ErrorAction Stop; " +
           # Must be a windowed .exe (not a DLL, not a console app that flashes a window) - else use the plain build.
           "`$b = [IO.File]::ReadAllBytes(`$out); `$pe = [BitConverter]::ToInt32(`$b, 0x3C); " +
           "if (([BitConverter]::ToUInt16(`$b, `$pe + 22) -band 0x2000) -or [BitConverter]::ToUInt16(`$b, `$pe + 24 + 68) -ne 2) { throw 'not a windowed exe' } } " +
           "catch { Remove-Item -LiteralPath `$out -Force -ErrorAction SilentlyContinue; " +
           "try { Add-Type -Path `$cs -OutputAssembly `$out -OutputType WindowsApplication -ErrorAction Stop } " +
           "catch { (`$_ | Out-String) | Set-Content -LiteralPath `$err; exit 1 } }"
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
    $p = Start-Process (Get-PsExe) -ArgumentList "-NoProfile -NonInteractive -WindowStyle Hidden -EncodedCommand $enc" -WindowStyle Hidden -Wait -PassThru
    if ($p.ExitCode -ne 0 -or -not (Test-Path -LiteralPath $new)) {
        $why = if (Test-Path -LiteralPath $err) { (Get-Content -LiteralPath $err -Raw).Trim() } else { "exit code $($p.ExitCode)" }
        Write-Log "Link router build FAILED: $why"
        throw "Couldn't build the link router, so nothing was changed. Antivirus or a company policy may be blocking it.`n`nDetails are in the log: $LogFile"
    }
    # A running exe can be renamed but not deleted, so the old one is moved aside first.
    $old = Join-Path $RouterDir 'ClaudeLinkRouter.old.exe'
    Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $RouterExe) { Move-Item -LiteralPath $RouterExe -Destination $old -Force }
    Move-Item -LiteralPath $new -Destination $RouterExe
    Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
    Set-Content -Path $RouterVerFile -Value $RouterVersion -NoNewline
    Write-Log "Built link router v$RouterVersion"
}

function Register-LinkRouter {
    # Per-user registration as a browser, so it's listed in Settings > Default apps. Doesn't make it the default.
    $icon = if (Test-Path $IconFile) { "`"$IconFile`",0" } else { "`"$RouterExe`",0" }
    $cls = "HKCU:\Software\Classes\$RouterProgId"
    Set-RegDefault $cls 'Claude Switcher link'
    Set-RegValue   $cls 'URL Protocol' ''
    Set-RegDefault "$cls\DefaultIcon" $icon
    Set-RegDefault "$cls\shell\open\command" "`"$RouterExe`" `"%1`""
    Set-RegValue "$cls\Application" 'ApplicationName' $RouterAppName
    Set-RegValue "$cls\Application" 'ApplicationIcon' $icon
    Set-RegValue "$cls\Application" 'ApplicationDescription' 'Opens links from Claude in the browser set for the Claude account in use.'
    # Windows remembers an .exe's display name the first time it sees it; set it so the old name isn't shown.
    Set-RegValue 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache' "$RouterExe.FriendlyAppName" $RouterAppName
    $app = "HKCU:\Software\Clients\StartMenuInternet\$RouterAppKey"
    Set-RegDefault $app $RouterAppName
    Set-RegDefault "$app\DefaultIcon" $icon
    Set-RegDefault "$app\shell\open\command" "`"$RouterExe`""
    Set-RegValue "$app\Capabilities" 'ApplicationName' $RouterAppName
    Set-RegValue "$app\Capabilities" 'ApplicationDescription' 'Opens links from the Claude desktop app in the browser set for the Claude account in use. Other links go to your usual browser.'
    Set-RegValue "$app\Capabilities" 'ApplicationIcon' $icon
    Set-RegValue "$app\Capabilities\URLAssociations" 'http'  $RouterProgId
    Set-RegValue "$app\Capabilities\URLAssociations" 'https' $RouterProgId
    Set-RegValue "$app\Capabilities\StartMenu" 'StartMenuInternet' $RouterAppKey
    Set-RegValue 'HKCU:\Software\RegisteredApplications' $RouterAppName "Software\Clients\StartMenuInternet\$RouterAppKey\Capabilities"
    Send-AssocChanged
}

function Unregister-LinkRouter {
    Remove-ItemProperty -LiteralPath 'HKCU:\Software\RegisteredApplications' -Name $RouterAppName -ErrorAction SilentlyContinue
    foreach ($k in "HKCU:\Software\Clients\StartMenuInternet\$RouterAppKey", "HKCU:\Software\Classes\$RouterProgId") {
        if (Test-Path -LiteralPath $k) { Remove-Item -LiteralPath $k -Recurse -Force -ErrorAction SilentlyContinue }
    }
    Send-AssocChanged
    Write-Log 'Link router unregistered'
}

function Write-RouteFile([bool]$on) {
    # What the router reads on every link. It reads the account marker itself, so a switch needs no rewrite.
    $inst = Get-ClaudeInstall
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add('# Written by Claude Switcher for ClaudeLinkRouter.exe. Changes here are overwritten.')
    $lines.Add("mode=$(if ($on) { 'on' } else { 'off' })")
    $lines.Add("marker=$(Join-Path $inst.DataDir $MarkerName)")
    $ev = "$(Get-Setting 'EverydayBrowser')"
    if ($ev) { $lines.Add("everyday=$ev") }
    $map = Get-WebMap
    foreach ($p in (Get-ProfileNames)) {
        $c = $map[$p]
        if (-not $c) { continue }
        $b = $Browsers | Where-Object Key -eq $c.Browser | Select-Object -First 1
        $exe = if ($b) { Get-BrowserExe $b }
        if ($exe -and (Test-Path -LiteralPath (Join-Path $b.UserData $c.Dir))) { $lines.Add("account=$p|$exe|$($c.Dir)") }
    }
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    $tmp = "$RouteFile.tmp"
    [IO.File]::WriteAllLines($tmp, $lines, (New-Object Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $tmp -Destination $RouteFile -Force
}

function Sync-LinkRouter([bool]$rebuild = $false) {
    # Keeps the router, its registration and route.txt in step with the settings. Cheap; safe to call often.
    $on = [bool](Get-Setting 'LinkRouter')
    $exists = Test-Path -LiteralPath $RouterExe
    if (-not $on -and -not $exists) { return }
    if ($on) {
        $ver = if (Test-Path $RouterVerFile) { (Get-Content $RouterVerFile -Raw).Trim() } else { '' }
        if ($rebuild -or -not $exists -or $ver -ne $RouterVersion) { Build-LinkRouter }
        Register-LinkRouter
    }
    Write-RouteFile $on
}

function Enable-LinkRouter {
    $names = @(Get-ProfileNames)
    $map = Get-WebMap
    $unset = @($names | Where-Object { -not $map[$_] })
    if ($unset.Count -eq $names.Count) {
        throw "Pick a web browser for your accounts first:`nright-click the tray icon > Settings > Web browser for <account>."
    }
    # Remember the browser everything else should keep opening in (the current default, unless that's us).
    $cur = Get-DefaultUrlProgId
    if ($cur -and $cur -ne $RouterProgId) {
        $cmd = Get-ProgIdCommand $cur
        if ($cmd) { Set-Setting 'EverydayBrowser' $cmd; Set-Setting 'EverydayProgId' $cur; Write-Log "Everyday browser: $cur = $cmd" }
    }
    if (-not "$(Get-Setting 'EverydayBrowser')") {
        $edge = Get-BrowserExe ($Browsers | Where-Object Key -eq 'edge' | Select-Object -First 1)
        if ($edge) { Set-Setting 'EverydayBrowser' "`"$edge`" --single-argument %1"; Set-Setting 'EverydayProgId' 'MSEdgeHTM' }
    }
    Set-Setting 'LinkRouter' $true
    try { Sync-LinkRouter $true } catch { Set-Setting 'LinkRouter' $false; throw }
    Write-Log 'Link routing turned on'

    $msg = "Link routing is on."
    if (Test-LinkRouterIsDefault) {
        $msg += "`n`n'$RouterAppName' is already your default browser - you're all set."
    } else {
        Start-Process (Get-DefaultAppsUri $RouterProgId)
        $msg += "`n`nOne step left, which Windows only lets you do yourself:`nin the Settings window that just opened, click 'Set default' for '$RouterAppName'.`n(If it isn't shown, search Default apps for 'Claude Switcher'.)"
    }
    $msg += "`n`nLinks from Claude will open in the browser set for the account Claude is on. Every other link keeps opening in your usual browser."
    if ($unset) { $msg += "`n`nNo browser is set for: $($unset -join ', '). Its links go to your usual browser until you pick one under Settings > Web browser for ..." }
    return $msg
}

function Disable-LinkRouter([bool]$uninstalling = $false) {
    Set-Setting 'LinkRouter' $false
    if (Test-Path -LiteralPath $RouterExe) { try { Write-RouteFile $false } catch { Write-Log "route.txt not updated: $($_.Exception.Message)" } }
    Write-Log 'Link routing turned off'
    if (Test-LinkRouterIsDefault) {
        # Still the default: leave it registered (it now passes every link to your usual browser), and send
        # the user to Settings to switch back. It's removed on the next turn-off / uninstall once it isn't.
        Start-Process (Get-DefaultAppsUri "$(Get-Setting 'EverydayProgId')")
        return "Link routing is off. Links now open in your usual browser.`n`nTo finish, click 'Set default' for your usual browser in the Settings window that just opened.$(if ($uninstalling) { "`nThe small router stays in $RouterDir until then so links keep working - delete that folder afterwards if you like." })"
    }
    Unregister-LinkRouter
    foreach ($f in $RouterExe, $RouterVerFile, (Join-Path $RouterDir 'ClaudeLinkRouter.cs'), $RouteFile) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue }
    return 'Link routing is off and the router has been removed.'
}

function Get-LinkRouterStatusText {
    if (-not (Get-Setting 'LinkRouter')) { return 'off' }
    if (-not (Test-Path -LiteralPath $RouterExe)) { return 'on, but the router is missing (turn it off and on again)' }
    if (Test-LinkRouterIsDefault) { return 'on (default browser)' }
    return "on, but NOT the default browser yet (currently: $(Get-DefaultUrlProgId))"
}

# ---- Backups of saved accounts --------------------------------------------------------------
# A backup is a copy of a PARKED account (never the one Claude is using), minus caches and big program
# files Claude re-downloads. Restoring puts the backed-up items back into the parked account; whatever
# they replace is set aside in profiles\_replaced-..., never deleted.
function Get-Backups([string]$name) {
    $dir = Join-Path $BackupsRoot $name
    @(Get-ChildItem -LiteralPath $dir -Directory -ErrorAction SilentlyContinue |
      Where-Object Name -match '^\d{8}-\d{6}$' | Sort-Object Name -Descending)
}

function Backup-Profile([string]$name, [bool]$onlyIfDue) {
    Test-ProfileName $name
    $keepN = [int](Get-Setting 'BackupKeep')
    if ($keepN -le 0) { return 'Backups are turned off (BackupKeep = 0).' }
    if ($onlyIfDue) {
        $last = Get-Backups $name | Select-Object -First 1
        if ($last) {
            $age = (Get-Date) - [datetime]::ParseExact($last.Name, 'yyyyMMdd-HHmmss', $null)
            if ($age.TotalHours -lt [double](Get-Setting 'BackupEveryHours')) { return "'$name' was backed up recently - skipped." }
        }
    }
    $lock = Enter-SwitchLock 30000
    if (-not $lock) { throw 'A switch is in progress - try the backup again in a moment.' }
    try {
        $inst = Get-ClaudeInstall
        if ((Get-ActiveProfile $inst) -eq $name) { throw "'$name' is the account Claude is using right now. Switch to another account first, then back it up." }
        $src = Get-ParkedPath $name
        $items = @(Get-ChildItem -LiteralPath $src -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne $MarkerName -and $BackupSkip -notcontains $_.Name })
        if (-not $items) { throw "There's no saved data for '$name' to back up yet." }
        $stamp   = Get-Date -Format 'yyyyMMdd-HHmmss'
        $dest    = Join-Path (Join-Path $BackupsRoot $name) $stamp
        $partial = "$dest.partial"
        New-Item -ItemType Directory -Path $partial -Force | Out-Null
        $t = Get-Date
        foreach ($it in $items) { Copy-Item -LiteralPath $it.FullName -Destination $partial -Recurse -Force }
        Rename-Item -LiteralPath $partial -NewName (Split-Path $dest -Leaf)
        $mb = [math]::Round(((Get-ChildItem -LiteralPath $dest -Recurse -File -Force | Measure-Object Length -Sum).Sum) / 1MB, 1)
        Write-Log ("Backed up '{0}' ({1} MB, {2:N1}s) -> {3}" -f $name, $mb, ((Get-Date) - $t).TotalSeconds, $dest)
        # Keep only the newest N.
        Get-Backups $name | Select-Object -Skip $keepN | ForEach-Object {
            Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue
            Write-Log "Removed old backup $($_.FullName)"
        }
        return "Backed up '$name' ($mb MB)."
    } catch {
        if ($partial -and (Test-Path -LiteralPath $partial)) { Remove-Item -LiteralPath $partial -Recurse -Force -ErrorAction SilentlyContinue }
        throw
    } finally { $lock.ReleaseMutex(); $lock.Dispose() }
}

function Restore-Profile([string]$name, [string]$stamp) {
    Test-ProfileName $name
    $lock = Enter-SwitchLock 5000
    if (-not $lock) { throw 'A switch or backup is in progress - try again in a moment.' }
    try {
        $inst = Get-ClaudeInstall
        if ((Get-ActiveProfile $inst) -eq $name) { throw "'$name' is the account Claude is using right now. Switch to another account first, then restore it." }
        $src = Join-Path (Join-Path $BackupsRoot $name) $stamp
        if (-not (Test-Path -LiteralPath $src)) { throw "Backup not found: $src" }
        $park = Get-ParkedPath $name
        New-Item -ItemType Directory -Path $park -Force | Out-Null
        $aside = Join-Path $ProfilesRoot ("_replaced-$name-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        foreach ($it in @(Get-ChildItem -LiteralPath $src -Force)) {
            $existing = Join-Path $park $it.Name
            if (Test-Path -LiteralPath $existing) {
                New-Item -ItemType Directory -Path $aside -Force | Out-Null
                Move-Item -LiteralPath $existing -Destination (Join-Path $aside $it.Name)
            }
            Copy-Item -LiteralPath $it.FullName -Destination $park -Recurse -Force
        }
        Set-Content -Path (Join-Path $park $MarkerName) -Value $name -NoNewline
        Write-Log "Restored '$name' from backup $stamp$(if (Test-Path $aside) { "; replaced items kept in $aside" })"
        return "Restored '$name' from the $stamp backup. Switch to it to use it."
    } finally { $lock.ReleaseMutex(); $lock.Dispose() }
}

# ---- Free up space --------------------------------------------------------------------------
function Clear-ParkedCaches {
    # Empties browser caches of accounts NOT in use. Claude rebuilds them when that account is next used.
    $lock = Enter-SwitchLock 5000
    if (-not $lock) { throw 'A switch or backup is in progress - try again in a moment.' }
    try {
        $active = Get-ActiveProfile (Get-ClaudeInstall)
        $bytes = 0
        foreach ($p in @(Get-ChildItem $ProfilesRoot -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '_*' -and $_.Name -ne $active })) {
            foreach ($c in $CacheItems) {
                $d = Join-Path $p.FullName $c
                if (Test-Path -LiteralPath $d) {
                    $bytes += (Get-ChildItem -LiteralPath $d -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
                    Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
        }
        $mb = [math]::Round($bytes / 1MB)
        Write-Log "Cleared caches of saved accounts: $mb MB"
        return "Freed $mb MB from the accounts you're not using."
    } finally { $lock.ReleaseMutex(); $lock.Dispose() }
}

# ---- Updates from GitHub releases (1.4) -------------------------------------------------------
# New versions are published as a setup program on the GitHub Releases page. The switcher checks once a
# day, never installs anything without a click, downloads only over HTTPS from that one repository, and
# runs the download only when it matches the SHA-256 digest GitHub computed for that release file.
function Test-UpdateChecksOn { "$(Get-Setting 'UpdateSource')".Trim() -ne 'off' }

function Use-Tls12 {
    # Windows PowerShell 5.1 may default to older TLS versions that GitHub refuses.
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
}

function ConvertTo-AppVersion([string]$text) {
    # 'v1.4' / '1.4.1' -> [version], or $null.
    $t = "$text".Trim().TrimStart('v', 'V')
    if ($t -notmatch '^\d+(\.\d+){0,3}$') { return $null }
    if ($t -notmatch '\.') { $t += '.0' }
    return [version]$t
}

function Get-UpdateCandidate {
    # The newest GitHub release, if it's newer than this version and has a setup program with a SHA-256
    # digest. Returns @{ Version; Url; Name; Sha256; Page; From } or $null. Never installs anything by itself.
    if (-not (Test-UpdateChecksOn)) { return $null }
    Use-Tls12
    # (Windows PowerShell 5.1 only accepts a user agent through -UserAgent, not in -Headers.)
    $rel = Invoke-RestMethod -Uri "https://api.github.com/repos/$GitHubRepo/releases/latest" -Headers @{ Accept = 'application/vnd.github+json' } -UserAgent "ClaudeSwitcher/$AppVersion" -UseBasicParsing -TimeoutSec 20
    $v = ConvertTo-AppVersion "$($rel.tag_name)"
    if (-not $v) { Write-Log "Update check: couldn't read the version in release tag '$($rel.tag_name)'"; return $null }
    if ($v -le (ConvertTo-AppVersion $AppVersion)) { return $null }
    $asset = @($rel.assets | Where-Object { $_.name -match $SetupAssetPattern }) | Select-Object -First 1
    if (-not $asset) { Write-Log "Update check: release $($rel.tag_name) has no setup program attached yet"; return $null }
    if ("$($asset.digest)" -notmatch '^sha256:([0-9a-fA-F]{64})$') {
        Write-Log "Update check: $($asset.name) has no SHA-256 digest from GitHub - ignored"
        return $null
    }
    return @{
        Version = "$($rel.tag_name)".TrimStart('v', 'V'); Url = "$($asset.browser_download_url)"; Name = "$($asset.name)"
        Sha256 = $Matches[1].ToLower(); Page = "$($rel.html_url)"; From = "GitHub release $($rel.tag_name)"
    }
}

function Install-Update($cand) {
    # Downloads the setup program and checks it against GitHub's SHA-256 digest before running it. A file
    # that doesn't match is deleted and nothing is installed. Setup keeps the accounts and settings and
    # restarts the tray icon; Claude itself isn't closed.
    if ($cand.Url -notlike "https://github.com/$GitHubRepo/releases/download/*") {
        throw "Refusing to download an update from an unexpected address: $($cand.Url)"
    }
    Use-Tls12
    $dir = Join-Path $env:TEMP 'ClaudeSwitcher-update'
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $file = Join-Path $dir $cand.Name
    Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    $old = $ProgressPreference; $ProgressPreference = 'SilentlyContinue'   # the progress bar makes downloads very slow in 5.1
    try {
        Invoke-WebRequest -Uri $cand.Url -OutFile $file -UseBasicParsing -TimeoutSec 600 -UserAgent "ClaudeSwitcher/$AppVersion"
    } finally { $ProgressPreference = $old }
    $hash = (Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash.ToLower()
    if ($hash -ne $cand.Sha256) {
        Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
        Write-Log "Update $($cand.Version) REFUSED: SHA-256 $hash doesn't match GitHub's digest $($cand.Sha256)"
        throw "The downloaded update didn't match the checksum GitHub published for it, so it was deleted and nothing was installed.`n`nTry again later, or download it yourself from $ReleasesPage"
    }
    Set-Setting 'UpdatePostponedUntil' ''
    Write-Log "Update $($cand.Version): $($cand.Name) matches GitHub's SHA-256 digest ($hash) - starting setup"
    Start-Process -FilePath $file -ArgumentList '/SILENT /SUPPRESSMSGBOXES /NORESTART'
}

function Invoke-UpgradeSteps {
    # Runs when this version starts for the first time after an update or reinstall. Updates always
    # replace the whole script with the newest version, so someone who skipped versions jumps straight
    # to the latest. Each future step below checks the version it came from, so they all run in order
    # for anyone who skipped releases. Settings from older versions are kept; new ones get defaults.
    $c = Get-Config
    $prev = if ($c.Contains('Version') -and $c['Version']) { "$($c['Version'])" } else { '0.0' }
    if ($prev -eq $AppVersion) { return }
    try { $prevV = [version]$prev } catch { $prevV = [version]'0.0' }
    Write-Log "First start of $AppVersion (settings were from $prev)"
    # One-time steps, oldest first:
    if ($prevV -lt [version]'1.4') {
        # 1.4 updates from GitHub. An update folder from an older version no longer applies; 'off' is kept.
        $src = "$(Get-Setting 'UpdateSource')".Trim()
        if ($src -and $src -ne 'off') { Set-Setting 'UpdateSource' ''; Write-Log "Update folder '$src' replaced by GitHub releases" }
    }
    Initialize-Settings
    Set-Setting 'Version' $AppVersion
}

function Show-UpdateDialog($cand) {
    # Update now / Postpone for N days / Ignore this version. Returns @{ Action; Days }.
    # Closing the window with X just asks again at the next daily check.
    $res = @{ Action = 'close'; Days = 0 }
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Claude Switcher update'
    $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
    $f.StartPosition = 'CenterScreen'; $f.TopMost = $true; $f.ShowInTaskbar = $true
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9)
    $f.ClientSize = New-Object System.Drawing.Size(430, 200)

    $msg = New-Object System.Windows.Forms.Label
    $msg.Location = New-Object System.Drawing.Point(15, 12); $msg.Size = New-Object System.Drawing.Size(400, 55)
    $msg.Text = "Claude Switcher $($cand.Version) is available. You have $AppVersion.`n`nUpdating downloads it from GitHub, checks it, and restarts the tray icon - it doesn't close Claude or touch your accounts."
    $f.Controls.Add($msg)

    $up = New-Object System.Windows.Forms.Button
    $up.Location = New-Object System.Drawing.Point(15, 75); $up.Size = New-Object System.Drawing.Size(400, 32)
    $up.Text = 'Update now'
    $up.add_Click({ $res.Action = 'update'; $f.Close() })
    $f.Controls.Add($up)
    $f.AcceptButton = $up

    $pl = New-Object System.Windows.Forms.Label
    $pl.Location = New-Object System.Drawing.Point(15, 124); $pl.Size = New-Object System.Drawing.Size(85, 20)
    $pl.Text = 'Postpone for'
    $f.Controls.Add($pl)
    $days = New-Object System.Windows.Forms.ComboBox
    $days.Location = New-Object System.Drawing.Point(100, 120); $days.Size = New-Object System.Drawing.Size(90, 24)
    $days.DropDownStyle = 'DropDownList'
    foreach ($d in 1..30) { [void]$days.Items.Add($(if ($d -eq 1) { '1 day' } else { "$d days" })) }
    $days.SelectedIndex = 6   # 7 days
    $f.Controls.Add($days)
    $post = New-Object System.Windows.Forms.Button
    $post.Location = New-Object System.Drawing.Point(200, 118); $post.Size = New-Object System.Drawing.Size(215, 28)
    $post.Text = 'Postpone'
    $post.add_Click({ $res.Action = 'postpone'; $res.Days = $days.SelectedIndex + 1; $f.Close() })
    $f.Controls.Add($post)

    $ign = New-Object System.Windows.Forms.Button
    $ign.Location = New-Object System.Drawing.Point(15, 158); $ign.Size = New-Object System.Drawing.Size(400, 28)
    $ign.Text = "Ignore $($cand.Version) (ask again when a newer version comes out)"
    $ign.add_Click({ $res.Action = 'ignore'; $f.Close() })
    $f.Controls.Add($ign)

    [void]$f.ShowDialog()
    $f.Dispose()
    return $res
}

# ---- Shortcuts ------------------------------------------------------------------------------
function Get-PsExe { Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe' }

function New-Shortcut([string]$path, [string]$arguments, [string]$desc, [bool]$visible = $false) {
    $wsh = New-Object -ComObject WScript.Shell
    $l = $wsh.CreateShortcut($path)
    $l.TargetPath       = Get-PsExe
    $style              = if ($visible) { '' } else { '-WindowStyle Hidden ' }
    $l.Arguments        = "-NoProfile -ExecutionPolicy Bypass $style-File `"$InstalledPs1`" $arguments"
    $l.Description      = $desc
    $l.WorkingDirectory = $InstallDir
    if (Test-Path $IconFile) { $l.IconLocation = "$IconFile,0" }
    $l.Save()
}

function Get-DesktopDir { [Environment]::GetFolderPath('Desktop') }

function New-ProfileShortcuts([string]$name, [bool]$desktop) {
    New-Item -ItemType Directory -Path $StartMenuDir -Force | Out-Null
    New-Shortcut (Join-Path $StartMenuDir "Claude ($name).lnk") "-Switch `"$name`"" "Open Claude signed in as $name"
    $d = Get-DesktopDir
    if ($desktop -and $d) { New-Shortcut (Join-Path $d "Claude ($name).lnk") "-Switch `"$name`"" "Open Claude signed in as $name" }
}

function Get-OurShortcuts {
    # Every shortcut anywhere we put them that points at this tool.
    $wsh = New-Object -ComObject WScript.Shell
    $dirs = @($StartMenuDir, (Get-DesktopDir), [Environment]::GetFolderPath('Startup')) | Where-Object { $_ -and (Test-Path $_) }
    foreach ($d in $dirs) {
        Get-ChildItem $d -Filter '*.lnk' -ErrorAction SilentlyContinue | Where-Object {
            try { $wsh.CreateShortcut($_.FullName).Arguments -like '*ClaudeSwitcher.ps1*' } catch { $false }
        }
    }
}

function Save-AppIcon {
    # Setup puts claude-switcher.ico next to the script. When the script is run from a copy of the
    # repository instead, take it from ..\assets. The old copy of the Claude app's icon is removed:
    # the switcher has its own icon and doesn't use Anthropic's logo.
    try {
        if (-not (Test-Path -LiteralPath $IconFile)) {
            $here = Split-Path -Parent $PSCommandPath
            foreach ($src in (Join-Path $here 'claude-switcher.ico'), (Join-Path $here '..\assets\claude-switcher.ico')) {
                if (Test-Path -LiteralPath $src) { Copy-Item -LiteralPath $src $IconFile -Force; break }
            }
        }
        Remove-Item -LiteralPath $OldIconFile -Force -ErrorAction SilentlyContinue
    } catch { Write-Log "Couldn't set up the switcher icon: $($_.Exception.Message)" }
}

function Stop-OtherTrays {
    try {
        Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
            Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -like '*ClaudeSwitcher.ps1*-Tray*' } |
            ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    } catch {}
}

function Start-TrayProcess {
    Start-Process (Get-PsExe) -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$InstalledPs1`" -Tray" -WindowStyle Hidden
}

# ---- Install / add / uninstall ---------------------------------------------------------------
function Read-Default([string]$prompt, [string]$default) {
    $v = Read-Host "$prompt [$default]"
    if ([string]::IsNullOrWhiteSpace($v)) { return $default } else { return $v.Trim() }
}

function Install-Switcher {
    Write-Host ''
    Write-Host "Claude Account Switcher $AppVersion - setup" -ForegroundColor Cyan
    Write-Host ''
    $inst = Get-ClaudeInstall
    $items = @(Get-ChildItem $inst.DataDir -Force -ErrorAction SilentlyContinue).Count
    if (-not (Test-Path $inst.DataDir) -or $items -lt 5) {
        throw "Couldn't find Claude's data at $($inst.DataDir).`nOpen Claude, sign in to one of your accounts, then run setup again."
    }

    $existing = Get-ActiveProfile $inst
    if ($existing) {
        # Already set up: this is an update. Keep the accounts as they are.
        $names = Get-ProfileNames
        if ($names -notcontains $existing) { $names = @($existing) + $names }
        Write-Host "Already set up - Claude is currently on '$existing'. Updating the tool and shortcuts."
    } else {
        $interactive = [Environment]::UserInteractive -and -not $CurrentProfile -and -not $FromInstaller
        if ($FromInstaller -and -not $CurrentProfile) {
            # Setup normally passes the names. If it didn't, reuse a saved account list before the defaults.
            $saved = @((Get-Config)['Profiles'] | Where-Object { $_ })
            if ($saved.Count) { $CurrentProfile = $saved[0]; if (-not $OtherProfiles) { $OtherProfiles = @($saved | Select-Object -Skip 1) } }
        }
        if (-not $CurrentProfile) {
            Write-Host 'Claude is signed in to one of your accounts right now. Give it a short name.'
            $CurrentProfile = if ($interactive) { Read-Default 'Name for the account signed in now' 'Work' } else { 'Work' }
        }
        Test-ProfileName $CurrentProfile
        if (-not $OtherProfiles) {
            $o = if ($interactive) { Read-Default 'Name for your other account (separate several with commas)' 'Personal' } else { 'Personal' }
            $OtherProfiles = $o -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ }
        }
        # Setup passes the names as one comma-separated string.
        $OtherProfiles = @($OtherProfiles | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        if (-not $OtherProfiles) { $OtherProfiles = @('Personal') }
        $OtherProfiles | ForEach-Object { Test-ProfileName $_ }
        $names = @($CurrentProfile) + @($OtherProfiles | Where-Object { $_ -ne $CurrentProfile }) | Select-Object -Unique

        # A leftover parked copy with this name (from an earlier install) is set aside, never deleted.
        $stale = Get-ParkedPath $CurrentProfile
        if (Test-Path $stale) {
            $keep = "_set-aside-$CurrentProfile-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
            Rename-Item -LiteralPath $stale -NewName $keep
            Write-Host "Found an old saved copy of '$CurrentProfile' - kept it as profiles\$keep (not deleted)."
            Write-Log  "Set aside old parked '$CurrentProfile' -> $keep"
        }
        Set-Content -Path (Join-Path $inst.DataDir $MarkerName) -Value $CurrentProfile -NoNewline
        Write-Log "Installed; current account tagged '$CurrentProfile'"
    }

    # Copy the tool to its permanent home.
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    New-Item -ItemType Directory -Path $ProfilesRoot -Force | Out-Null
    if ($PSCommandPath -ne $InstalledPs1) { Copy-Item $PSCommandPath $InstalledPs1 -Force }
    try { Unblock-File $InstalledPs1 } catch {}
    $notesSrc = Join-Path (Split-Path -Parent $PSCommandPath) 'RELEASE-NOTES.txt'
    if ((Test-Path -LiteralPath $notesSrc) -and (Split-Path -Parent $PSCommandPath) -ne $InstallDir) { Copy-Item -LiteralPath $notesSrc $InstallDir -Force }
    Save-ProfileNames $names
    Invoke-UpgradeSteps
    Initialize-Settings
    Set-Setting 'LastClaudeVersion' "$($inst.Version)"
    Save-AppIcon
    try { Sync-LinkRouter } catch { Write-Host "Link routing couldn't be updated: $($_.Exception.Message)" -ForegroundColor Yellow }

    # Shortcuts
    $desktop = -not $NoDesktopShortcuts
    foreach ($n in $names) { New-ProfileShortcuts $n $desktop }
    New-Shortcut (Join-Path $StartMenuDir 'Claude Switcher (tray).lnk') '-Tray' 'Tray icon for switching Claude accounts'
    # Installed by the setup program: its own uninstaller is in the Start menu and in Windows Settings > Apps.
    if (-not $FromInstaller) { New-Shortcut (Join-Path $StartMenuDir 'Uninstall Claude Switcher.lnk') '-Uninstall' 'Remove Claude Switcher' $true }
    $startupDir = [Environment]::GetFolderPath('Startup')
    if ($startupDir) {
        $startupLnk = Join-Path $startupDir 'Claude Switcher (tray).lnk'
        if (-not $NoStartup) { New-Shortcut $startupLnk '-Tray' 'Tray icon for switching Claude accounts' }
        elseif (Test-Path $startupLnk) { Remove-Item $startupLnk -Force }
    }

    # (Re)start the tray icon on the new version.
    Stop-OtherTrays
    Start-TrayProcess

    Write-Host ''
    Write-Host 'Done!' -ForegroundColor Green
    Write-Host "  Accounts:   $($names -join ', ')   (Claude is on '$(Get-ActiveProfile $inst)' now)"
    Write-Host "  Switch from the Claude icon by the clock (right-click), or the 'Claude (name)' shortcuts$(if ($desktop) {' on your desktop'} else {' in the Start menu'})."
    Write-Host "  The first time you switch to a new account, Claude opens signed out - sign in once and it's saved."
    if (-not $NoStartup) { Write-Host '  The tray icon starts automatically when you sign in to Windows.' }
    Write-Host ''
}

function Add-SwitcherProfile([string]$name) {
    $name = $name.Trim()
    Test-ProfileName $name
    $names = Get-ProfileNames
    if ($names -contains $name) { throw "There's already an account called '$name'." }
    $names = @($names) + $name
    Save-ProfileNames $names
    $desktop = [bool](Get-OurShortcuts | Where-Object { $_.DirectoryName -eq (Get-DesktopDir) })
    if (Test-Path $InstalledPs1) { New-ProfileShortcuts $name $desktop }
    try { Sync-LinkRouter } catch { Write-Log "Link router not updated: $($_.Exception.Message)" }
    Write-Log "Added account '$name'"
    return $name
}

function Uninstall-Switcher {
    $inst = $null; try { $inst = Get-ClaudeInstall } catch {}
    $active = if ($inst) { Get-ActiveProfile $inst } else { $null }
    $parked = @(Get-ChildItem $ProfilesRoot -Directory -ErrorAction SilentlyContinue | Where-Object Name -notlike '_*' |
                Where-Object { Get-ChildItem $_.FullName -Force | Where-Object Name -ne $MarkerName })

    Write-Host ''
    Write-Host 'Uninstall Claude Account Switcher' -ForegroundColor Cyan
    if ($active) { Write-Host "Claude will stay signed in to '$active'." }
    if ($parked) {
        Write-Host "Your other saved account(s) - $(($parked | ForEach-Object Name) -join ', ') - will be KEPT in:" -ForegroundColor Yellow
        Write-Host "  $ProfilesRoot"
        Write-Host '  (Reinstall later and they come back. Or delete that folder yourself if you no longer need them.)'
    }
    if (-not $Force -and -not $FromInstaller -and [Environment]::UserInteractive) {
        $ok = Read-Host 'Remove the switcher? (Y/N)'
        if ($ok -notmatch '^[Yy]') { Write-Host 'Cancelled - nothing was changed.'; return }
    }
    Stop-OtherTrays
    $routerNote = $null
    if ((Get-Setting 'LinkRouter') -or (Test-Path -LiteralPath $RouterExe)) {
        try { $routerNote = Disable-LinkRouter $true } catch { $routerNote = "Link routing: $($_.Exception.Message)" }
        Write-Host $routerNote -ForegroundColor Yellow
    }
    Get-OurShortcuts | ForEach-Object { Remove-Item $_.FullName -Force -ErrorAction SilentlyContinue }
    if (Test-Path $StartMenuDir) { Remove-Item $StartMenuDir -Recurse -Force -ErrorAction SilentlyContinue }
    if ($inst -and $active) { Remove-Item (Join-Path $inst.DataDir $MarkerName) -Force -ErrorAction SilentlyContinue }
    foreach ($f in $ConfigFile, $IconFile, $OldIconFile, $InstalledPs1) { Remove-Item $f -Force -ErrorAction SilentlyContinue }
    Write-Log 'Uninstalled'
    Write-Host 'Removed. Shortcuts, tray icon and settings are gone.' -ForegroundColor Green
    if (-not $parked) { Write-Host "You can delete $InstallDir if you like (it only holds the log now)." }
    if ($FromInstaller) {
        $m = 'Claude Switcher has been removed.'
        if ($active) { $m += "`n`nClaude stays signed in to '$active'." }
        if ($parked) { $m += "`n`nYour other saved account(s) - $(($parked | ForEach-Object Name) -join ', ') - are kept in $ProfilesRoot. Reinstall and they come back, or delete that folder yourself if you don't need them." }
        if ($routerNote) { $m += "`n`n$routerNote" }
        Show-Message -Text $m -Icon Information | Out-Null
    } elseif (-not $Force -and [Environment]::UserInteractive) { [void](Read-Host 'Press Enter to close') }
}

# ---- Diagnose -------------------------------------------------------------------------------
function Get-DiagnoseText {
    $inst = Get-ClaudeInstall
    $active = Get-ActiveProfile $inst
    $layout = @(Test-DataLayout $inst $null)
    [pscustomobject]@{
        SwitcherVersion = $AppVersion
        InstallType     = $inst.Type
        ClaudeVersion   = $inst.Version
        DataFolder      = $inst.DataDir
        DataFolderOK    = Test-Path $inst.DataDir
        DataItems       = @(Get-ChildItem $inst.DataDir -Force -ErrorAction SilentlyContinue).Count
        DataLastUsed    = (Get-ChildItem $inst.DataDir -Recurse -Depth 2 -File -Force -ErrorAction SilentlyContinue |
                           Sort-Object LastWriteTime -Descending | Select-Object -First 1).LastWriteTime
        CurrentAccount  = if ($active) { $active } else { '(not set up - run the setup program)' }
        Accounts        = (Get-ProfileNames) -join ', '
        SavedAccounts   = (Get-ChildItem $ProfilesRoot -Directory -ErrorAction SilentlyContinue | Where-Object Name -notlike '_*' | ForEach-Object Name) -join ', '
        SetAside        = (Get-ChildItem $ProfilesRoot -Directory -ErrorAction SilentlyContinue | Where-Object Name -like '_*' | ForEach-Object Name) -join ', '
        ClaudeRunning   = [bool](Get-ClaudeProcesses $inst)
        LayoutCheck     = $(if ($layout.Count) { $layout -join ' | ' } else { 'OK' })
        SharedItems     = (Get-SharedItemNames $inst) -join ', '
        Backups         = ((Get-ProfileNames) | ForEach-Object { "$_ x$(@(Get-Backups $_).Count)" }) -join ', '
        Hotkey          = $(if (Get-Setting 'Hotkey') { Get-Setting 'Hotkey' } else { '(off)' })
        Updates         = $(if (Test-UpdateChecksOn) { "GitHub releases ($GitHubRepo), checked daily; downloads must match GitHub's SHA-256 digest" } else { '(off)' })
        SwitchCooldown  = "$(Get-Setting 'SwitchCooldownSeconds')s"
        LinkRouting     = Get-LinkRouterStatusText
        DefaultBrowser  = Get-DefaultUrlProgId
        Settings        = $ConfigFile
        Log             = $LogFile
    } | Format-List | Out-String -Width 200
}

function Show-Diagnose { Write-Host (Get-DiagnoseText) }

function Show-StatusWindow {
    # The same information as running the script with no options, in a window with a Copy button,
    # so nobody needs PowerShell to check on the switcher or send its status to whoever supports it.
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $text = try { (Get-DiagnoseText).Trim() } catch { "Couldn't read the status: $($_.Exception.Message)" }
    $f = New-Object System.Windows.Forms.Form
    $f.Text = "Claude Switcher $AppVersion - status"
    $f.StartPosition = 'CenterScreen'; $f.TopMost = $true; $f.MinimizeBox = $false
    $f.ClientSize = New-Object System.Drawing.Size(760, 460)
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9)
    $tb = New-Object System.Windows.Forms.TextBox
    $tb.Multiline = $true; $tb.ReadOnly = $true; $tb.ScrollBars = 'Both'; $tb.WordWrap = $false
    $tb.Font = New-Object System.Drawing.Font('Consolas', 9)
    $tb.Location = New-Object System.Drawing.Point(10, 10); $tb.Size = New-Object System.Drawing.Size(740, 400)
    $tb.Anchor = 'Top, Bottom, Left, Right'
    $tb.Text = ($text -replace "`r?`n", "`r`n")
    $f.Controls.Add($tb)
    $copy = New-Object System.Windows.Forms.Button
    $copy.Text = 'Copy to clipboard'; $copy.Size = New-Object System.Drawing.Size(140, 30)
    $copy.Location = New-Object System.Drawing.Point(10, 420); $copy.Anchor = 'Bottom, Left'
    $copy.add_Click({ [System.Windows.Forms.Clipboard]::SetText($tb.Text); $copy.Text = 'Copied' })
    $f.Controls.Add($copy)
    $close = New-Object System.Windows.Forms.Button
    $close.Text = 'Close'; $close.Size = New-Object System.Drawing.Size(100, 30)
    $close.Location = New-Object System.Drawing.Point(650, 420); $close.Anchor = 'Bottom, Right'
    $close.add_Click({ $f.Close() })
    $f.Controls.Add($close); $f.CancelButton = $close
    $tb.SelectionStart = 0; $tb.SelectionLength = 0
    [void]$f.ShowDialog()
    $f.Dispose()
}

# ---- Bug reports (1.5) ----------------------------------------------------------------------
function Protect-ReportText([string]$t) {
    # Blank out what could identify the person before a report leaves the PC.
    # Web addresses keep only the site: a link's path or query can hold sign-in codes or private pages.
    $t = [regex]::Replace($t, '(?i)\b((?:https?|ftp)://[^/\s?#<>"'']+)[^\s"'']*', '$1/...')
    $t = [regex]::Replace($t, '[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}', '<email>')
    foreach ($p in @(@($env:USERPROFILE, '%USERPROFILE%'), @($env:USERNAME, '<user>'), @($env:COMPUTERNAME, '<pc>'))) {
        if ($p[0] -and $p[0].Length -ge 2) { $t = [regex]::Replace($t, [regex]::Escape($p[0]), $p[1], 'IgnoreCase') }
    }
    return $t
}

function Get-LogTail([string]$path, [int]$lines) {
    if (-not (Test-Path -LiteralPath $path)) { return '(none)' }
    try { return ((Get-Content -LiteralPath $path -Tail $lines -ErrorAction Stop) -join "`r`n") } catch { return "(couldn't read: $($_.Exception.Message))" }
}

function New-BugReport {
    # One text file on the Desktop with the status, settings and recent log, ready to attach to an
    # email or a GitHub issue. Returns its path.
    $os = try { (Get-CimInstance Win32_OperatingSystem -ErrorAction Stop | ForEach-Object { "$($_.Caption) $($_.Version) build $($_.BuildNumber)" }) } catch { [Environment]::OSVersion.VersionString }
    $status = try { (Get-DiagnoseText).Trim() } catch { "Couldn't read the status: $($_.Exception.Message)" }
    $cfg = if (Test-Path -LiteralPath $ConfigFile) { try { Get-Content -LiteralPath $ConfigFile -Raw } catch { '(unreadable)' } } else { '(none)' }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine("Claude Account Switcher bug report")
    [void]$sb.AppendLine("Created:          $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')")
    [void]$sb.AppendLine("Switcher version: $AppVersion")
    [void]$sb.AppendLine("Windows:          $os")
    [void]$sb.AppendLine("PowerShell:       $($PSVersionTable.PSVersion)")
    [void]$sb.AppendLine("Detailed logging: $(if (Get-Setting 'DetailedLogging') { 'on' } else { 'off' })")
    [void]$sb.AppendLine("Your Windows user name, PC name and email addresses have been replaced with <user>, <pc> and <email>, and web addresses cut to the site name.")
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('==== Status ====')
    [void]$sb.AppendLine($status)
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('==== Settings (config.json) ====')
    [void]$sb.AppendLine($cfg.Trim())
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('==== Log (last 1500 lines of switcher.log) ====')
    [void]$sb.AppendLine((Get-LogTail $LogFile 1500))
    [void]$sb.AppendLine('')
    [void]$sb.AppendLine('==== Link router log (last 200 lines) ====')
    [void]$sb.AppendLine((Get-LogTail (Join-Path $InstallDir 'router.log') 200))
    $desk = [Environment]::GetFolderPath('Desktop')
    if (-not $desk -or -not (Test-Path -LiteralPath $desk)) { $desk = $InstallDir }
    $path = Join-Path $desk ("ClaudeSwitcher-bug-report-{0}.txt" -f (Get-Date -Format 'yyyyMMdd-HHmm'))
    Set-Content -LiteralPath $path -Value (Protect-ReportText $sb.ToString()) -Encoding UTF8
    Write-Log "Bug report saved: $path"
    return $path
}

function Test-ClassicOutlook {
    # Only classic Outlook can open an email with a file already attached. It must be installed,
    # set up (a mail profile exists) and not switched over to the new Outlook.
    foreach ($v in '16.0', '15.0') {
        $pref = Get-ItemProperty "HKCU:\Software\Microsoft\Office\$v\Outlook\Preferences" -ErrorAction SilentlyContinue
        if ($pref -and $pref.PSObject.Properties['UseNewOutlook'] -and $pref.UseNewOutlook -eq 1) { return $false }
        if (@(Get-ChildItem "HKCU:\Software\Microsoft\Office\$v\Outlook\Profiles" -ErrorAction SilentlyContinue).Count) { return $true }
    }
    return $false
}

function Send-BugReportEmail([string]$path) {
    # Classic Outlook: a new email with the address, subject, message AND the report attached.
    # Anything else (new Outlook, Gmail in a browser, ...): a new email with everything filled in,
    # plus a folder window with the report selected, ready to drag into the email.
    # Returns $true when the report was attached for them.
    $subject = "Claude Account Switcher $AppVersion - bug report"
    $file = Split-Path -Leaf $path
    $body = "What happened:`r`n`r`n`r`nWhat I expected to happen:`r`n`r`n`r`nAnything else (when it started, what I tried):`r`n`r`n`r`n(The bug report file, $file, is attached.)"
    if (Test-ClassicOutlook) {
        try {
            $ol = New-Object -ComObject Outlook.Application
            $mail = $ol.CreateItem(0)
            $mail.To = $SupportEmail
            $mail.Subject = $subject
            $mail.Body = $body
            [void]$mail.Attachments.Add($path)
            $mail.Display($false)
            Write-Log 'Bug report email opened in Outlook with the report attached'
            return $true
        } catch { Write-Log "Couldn't use Outlook for the bug report email ($($_.Exception.Message)) - using the default email app" }
    }
    $body2 = $body.Replace("(The bug report file, $file, is attached.)", "(Please attach the bug report file: $file. It's on your Desktop and selected in the folder window that just opened.)")
    $uri = "mailto:$($SupportEmail)?subject=$([uri]::EscapeDataString($subject))&body=$([uri]::EscapeDataString($body2))"
    try { Start-Process $uri } catch { Write-Log "No default email app could be opened: $($_.Exception.Message)" }
    Start-Process explorer.exe "/select,`"$path`""
    return $false
}

function Show-ReportDialog($notify) {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing
    $detailed = [bool](Get-Setting 'DetailedLogging')
    $f = New-Object System.Windows.Forms.Form
    $f.Text = 'Claude Switcher - report a problem'
    $f.StartPosition = 'CenterScreen'; $f.TopMost = $true; $f.MinimizeBox = $false; $f.MaximizeBox = $false
    $f.FormBorderStyle = 'FixedDialog'
    $f.Font = New-Object System.Drawing.Font('Segoe UI', 9.5)
    $f.ClientSize = New-Object System.Drawing.Size(540, 380)
    if (Test-Path $IconFile) { try { $f.Icon = New-Object System.Drawing.Icon($IconFile) } catch {} }
    $lbl = New-Object System.Windows.Forms.Label
    $lbl.Location = New-Object System.Drawing.Point(16, 14); $lbl.Size = New-Object System.Drawing.Size(508, 250)
    $tip = if ($detailed) { 'Detailed logging is on, so the report has the most information.' } else {
        'Tip: for the most useful report, click "Turn on detailed logging", make the problem happen again, then come back here.' }
    $lbl.Text = "This makes one text file on your Desktop with the switcher's version, status, settings and recent log, so the problem can be found and fixed.`r`n`r`n" +
        "It never includes passwords or sign-ins. Your Windows user name, PC name and email addresses are blanked out, and web addresses are cut to the site name. You can open the file and read it before sending.`r`n`r`n" +
        "Email it: opens a new email to $SupportEmail with the report ready to attach.`r`nOpen on GitHub: report it publicly so others can see the fix.`r`n`r`n$tip"
    $f.Controls.Add($lbl)
    $mk = {
        param($text, $x, $w)
        $b = New-Object System.Windows.Forms.Button
        $b.Text = $text; $b.Location = New-Object System.Drawing.Point($x, 330); $b.Size = New-Object System.Drawing.Size($w, 32)
        $f.Controls.Add($b); $b
    }
    $bEmail = & $mk 'Email it' 16 100
    $bGit   = & $mk 'Open on GitHub' 122 120
    $bSave  = & $mk 'Just save the file' 248 130
    $bClose = & $mk 'Cancel' 424 100
    $f.AcceptButton = $bEmail; $f.CancelButton = $bClose
    if (-not $detailed) {
        $bOn = New-Object System.Windows.Forms.Button
        $bOn.Text = 'Turn on detailed logging'; $bOn.Location = New-Object System.Drawing.Point(16, 280); $bOn.Size = New-Object System.Drawing.Size(200, 30)
        $bOn.add_Click({
            Set-Setting 'DetailedLogging' $true
            Write-Log 'Detailed logging turned on (from Report a problem)'
            $f.Close()
            & $notify 'Detailed logging is on. Make the problem happen again, then choose Report a problem.'
        })
        $f.Controls.Add($bOn)
    }
    $run = {
        param($how)
        try {
            $path = New-BugReport
            switch ($how) {
                'email' {
                    if (Send-BugReportEmail $path) { & $notify 'Your email is ready with the report attached. Add what happened, then send it.' }
                    else { & $notify 'Your email is ready. Drag the selected report file into it, add what happened, then send it.' }
                }
                'github' {
                    Start-Process "https://github.com/$GitHubRepo/issues/new/choose"
                    Start-Process explorer.exe "/select,`"$path`""
                    & $notify 'Drag the selected report file into the GitHub issue form.'
                }
                default {
                    Start-Process explorer.exe "/select,`"$path`""
                    & $notify "Saved on your Desktop: $(Split-Path -Leaf $path)"
                }
            }
        } catch { Show-Message -Text "Couldn't create the bug report: $($_.Exception.Message)" -Icon Error | Out-Null }
        $f.Close()
    }
    $bEmail.add_Click({ & $run 'email' })
    $bGit.add_Click({ & $run 'github' })
    $bSave.add_Click({ & $run 'save' })
    $bClose.add_Click({ $f.Close() })
    [void]$f.ShowDialog()
}

# ---- Tray icon ------------------------------------------------------------------------------
$BadgeColors = @('#2563EB', '#16A34A', '#9333EA', '#DC2626', '#0D9488', '#CA8A04')   # by account order

function New-AccountIcon([string]$name, [int]$index, $baseIcon) {
    # The switcher's icon with a colored badge and the account's first letter in the corner.
    Add-Type -AssemblyName System.Drawing
    $bmp = New-Object System.Drawing.Bitmap 32, 32
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
        $g.SmoothingMode     = 'AntiAlias'
        $g.TextRenderingHint = 'AntiAliasGridFit'
        if ($baseIcon) { $g.DrawIcon($baseIcon, (New-Object System.Drawing.Rectangle 0, 0, 32, 32)) }
        $color = [System.Drawing.ColorTranslator]::FromHtml($BadgeColors[$index % $BadgeColors.Count])
        $brush = New-Object System.Drawing.SolidBrush $color
        $g.FillEllipse($brush, 13, 13, 19, 19)
        $g.DrawEllipse((New-Object System.Drawing.Pen ([System.Drawing.Color]::White), 1.5), 13, 13, 19, 19)
        $letter = if ($name) { $name.Substring(0, 1).ToUpper() } else { '?' }
        $font = New-Object System.Drawing.Font 'Segoe UI', 10, ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
        $fmt = New-Object System.Drawing.StringFormat
        $fmt.Alignment = 'Center'; $fmt.LineAlignment = 'Center'
        $g.DrawString($letter, $font, [System.Drawing.Brushes]::White, (New-Object System.Drawing.RectangleF 13, 13.5, 19, 19), $fmt)
    } finally { $g.Dispose() }
    return [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}

function Initialize-HotkeyType {
    if ('ClaudeSwitcherHotkey' -as [type]) { return }
    Add-Type -ReferencedAssemblies System.Windows.Forms -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Windows.Forms;
public class ClaudeSwitcherHotkey : NativeWindow, IDisposable {
    [DllImport("user32.dll")] static extern bool RegisterHotKey(IntPtr hWnd, int id, uint mods, uint vk);
    [DllImport("user32.dll")] static extern bool UnregisterHotKey(IntPtr hWnd, int id);
    const int Id = 0xC1A0;
    public event EventHandler Pressed;
    public bool Registered;
    public ClaudeSwitcherHotkey(uint mods, uint vk) {
        CreateHandle(new CreateParams());
        Registered = RegisterHotKey(Handle, Id, mods | 0x4000 /* MOD_NOREPEAT */, vk);
    }
    protected override void WndProc(ref Message m) {
        if (m.Msg == 0x0312 /* WM_HOTKEY */ && Pressed != null) Pressed(this, EventArgs.Empty);
        base.WndProc(ref m);
    }
    public void Dispose() {
        if (Registered) UnregisterHotKey(Handle, Id);
        DestroyHandle();
    }
}
'@
}

function ConvertTo-Hotkey([string]$text) {
    # 'Ctrl+Alt+F8' -> @{ Mods; Vk }. Throws on anything it can't read.
    $mods = 0; $key = $null
    foreach ($part in ($text -split '\+' | ForEach-Object { $_.Trim() } | Where-Object { $_ })) {
        # (if/elseif, not 'switch': this script has a -Switch parameter - see the entry point)
        if     ($part -match '^(ctrl|control)$') { $mods = $mods -bor 2 }
        elseif ($part -match '^alt$')            { $mods = $mods -bor 1 }
        elseif ($part -match '^shift$')          { $mods = $mods -bor 4 }
        elseif ($part -match '^win$')            { $mods = $mods -bor 8 }
        else                                     { $key = [System.Windows.Forms.Keys]$part }
    }
    if (-not $key -or $mods -eq 0) { throw "Can't use '$text' as a shortcut - it needs at least one of Ctrl/Alt/Shift/Win plus a key, like Ctrl+Alt+F8." }
    return @{ Mods = [uint32]$mods; Vk = [uint32][int]$key }
}

function Get-NextProfile([string]$active) {
    $names = @(Get-ProfileNames)
    if ($names.Count -lt 2) { return $null }
    $i = [array]::IndexOf($names, $active)
    return $names[($i + 1) % $names.Count]
}

function Start-Tray {
    Add-Type -AssemblyName System.Windows.Forms, System.Drawing, Microsoft.VisualBasic
    $single = New-Object System.Threading.Mutex($false, 'Local\ClaudeSwitcher-Tray')
    try { if (-not $single.WaitOne(0)) { return } } catch [System.Threading.AbandonedMutexException] {}   # one tray only
    [System.Windows.Forms.Application]::EnableVisualStyles()
    Invoke-UpgradeSteps
    Initialize-Settings
    try { Sync-LinkRouter } catch { Write-Log "Link router not updated at start: $($_.Exception.Message)" }

    # Shared, mutable state for the event handlers below (handlers can't assign to these variables
    # directly, so everything they change lives in this hashtable).
    $state = @{ Last = $null; Icons = @{}; Update = $null; MutexReleased = $false; Hotkey = $null; HotkeyText = ''; Inst = $null; Dialog = $false }
    # Current account, using a remembered install lookup (Get-ClaudeInstall is slow to call every 2s).
    $getActive = { try { if (-not $state.Inst) { $state.Inst = Get-ClaudeInstall }; Get-ActiveProfile $state.Inst } catch { $null } }

    $base = $null
    try {
        if (Test-Path $IconFile) { $base = New-Object System.Drawing.Icon($IconFile, 32, 32) }
    } catch {}
    $ni = New-Object System.Windows.Forms.NotifyIcon
    $ni.Icon = if ($base) { $base } else { [System.Drawing.SystemIcons]::Application }
    $ni.Visible = $true
    $menu = New-Object System.Windows.Forms.ContextMenuStrip

    $showError = { param($msg) Show-Message -Text $msg -Icon Error | Out-Null }
    $notify    = { param($msg) $ni.ShowBalloonTip(3000, 'Claude Switcher', $msg, 'Info') }

    $setIcon = {
        param($active)
        $names = @(Get-ProfileNames)
        $tip = "Claude: $(if ($active) { $active } else { 'not set up' })$(if ($state.HotkeyText) { "  ($($state.HotkeyText) to switch)" })"
        if ($tip.Length -gt 63) { $tip = $tip.Substring(0, 63) }   # Windows limit; longer text throws
        $ni.Text = $tip
        if (-not $active) { return }
        if (-not $state.Icons.ContainsKey($active)) {
            try { $state.Icons[$active] = New-AccountIcon $active ([math]::Max(0, [array]::IndexOf($names, $active))) $base } catch {}
        }
        if ($state.Icons[$active]) { $ni.Icon = $state.Icons[$active] }
    }

    $doSwitch = {
        param($target)
        if (-not $target) { return }
        try {
            if ((Get-SwitchCooldownLeft) -gt 0) { Write-Log "Switch to '$target' ignored - just switched (cooldown)"; return }
            & $notify "Switching to $target..."
            Switch-ClaudeProfile $target
            if ($script:SwitchSkipped) { & $notify 'Just switched - a repeated switch request was ignored.' }
        } catch { & $showError $_.Exception.Message }
    }

    $exitForUpdate = {
        # Used after starting the update's setup: setup restarts the tray on the new version, so this one quits.
        $ni.Visible = $false
        $single.ReleaseMutex(); $state.MutexReleased = $true
        [System.Windows.Forms.Application]::Exit()
    }

    $offerUpdate = {
        # Automatic checks respect "Ignore this version" and "Postpone"; a manual check always asks.
        param($cand, [bool]$manual)
        if (-not $manual) {
            if ("$(Get-Setting 'UpdateIgnoredVersion')" -eq $cand.Version) { return }
            $until = $null
            try { $until = [datetime]::Parse("$(Get-Setting 'UpdatePostponedUntil')", $null, [Globalization.DateTimeStyles]::RoundtripKind) } catch {}
            if ($until -and (Get-Date) -lt $until) { return }
        }
        if ($state.Dialog) { return }   # already showing
        $state.Dialog = $true
        try { $r = Show-UpdateDialog $cand } finally { $state.Dialog = $false }
        if ($r.Action -eq 'update') {
            try { & $notify "Downloading Claude Switcher $($cand.Version)..."; Install-Update $cand; & $exitForUpdate } catch { & $showError $_.Exception.Message }
        } elseif ($r.Action -eq 'postpone') {
            $when = (Get-Date).Date.AddDays($r.Days)
            Set-Setting 'UpdatePostponedUntil' $when.ToString('o')
            Write-Log "Update $($cand.Version) postponed until $($when.ToString('d'))"
            & $notify "OK - you'll be asked again on $($when.ToString('dddd, MMM d')). You can update any time from the tray menu."
        } elseif ($r.Action -eq 'ignore') {
            Set-Setting 'UpdateIgnoredVersion' $cand.Version
            Write-Log "Update $($cand.Version) ignored"
            & $notify "OK - $($cand.Version) won't be offered again. You'll be told when a newer version comes out, and you can still update from the tray menu."
        }
    }

    $checkUpdate = {
        param([bool]$announce)
        try {
            Set-Setting 'LastUpdateCheck' (Get-Date).ToString('o')
            $state.Update = Get-UpdateCandidate
            if ($state.Update) { & $offerUpdate $state.Update $announce }
            elseif ($announce) {
                & $notify $(if (Test-UpdateChecksOn) { "You have the latest version ($AppVersion)." } else { 'Update checks are off. Settings > Check for updates automatically.' })
            }
        } catch { Write-Log "Update check failed: $($_.Exception.Message)"; if ($announce) { & $showError $_.Exception.Message } }
    }

    $build = {
        $menu.Items.Clear()
        $active = & $getActive
        & $setIcon $active
        $names = @(Get-ProfileNames)

        $head = New-Object System.Windows.Forms.ToolStripMenuItem("Claude Switcher $AppVersion - on $(if ($active) { $active } else { '?' })")
        $head.Enabled = $false
        [void]$menu.Items.Add($head)
        if ($state.Update) {
            $upd = New-Object System.Windows.Forms.ToolStripMenuItem("Version $($state.Update.Version) available - update...")
            $upd.Font = New-Object System.Drawing.Font($upd.Font, [System.Drawing.FontStyle]::Bold)
            $upd.add_Click({ & $offerUpdate $state.Update $true })
            [void]$menu.Items.Add($upd)
        }
        [void]$menu.Items.Add('-')

        # Switching
        foreach ($p in $names) {
            $item = New-Object System.Windows.Forms.ToolStripMenuItem("Switch to $p")
            $item.Tag = $p
            $item.Checked = ($p -eq $active)
            if ($state.HotkeyText -and $p -eq (Get-NextProfile $active)) { $item.ShortcutKeyDisplayString = $state.HotkeyText }
            $item.add_Click({ param($s, $e) & $doSwitch $s.Tag })
            [void]$menu.Items.Add($item)
        }
        [void]$menu.Items.Add('-')

        # Web
        $webHome = New-Object System.Windows.Forms.ToolStripMenuItem('Open Claude on the web')
        $webHome.add_Click({ try { Open-ClaudeWeb $null 'home' } catch { & $showError $_.Exception.Message } })
        [void]$menu.Items.Add($webHome)
        $webConn = New-Object System.Windows.Forms.ToolStripMenuItem('Open Connectors page')
        $webConn.add_Click({ try { Open-ClaudeWeb $null 'connectors' } catch { & $showError $_.Exception.Message } })
        [void]$menu.Items.Add($webConn)
        if ((Get-Setting 'LinkRouter') -and -not (Test-LinkRouterIsDefault)) {
            # Turned on, but Windows' default browser isn't the router (not set yet, or reset by Windows/a browser).
            $fin = New-Object System.Windows.Forms.ToolStripMenuItem('Finish link routing: set it as default browser...')
            $fin.Font = New-Object System.Drawing.Font($fin.Font, [System.Drawing.FontStyle]::Bold)
            $fin.add_Click({
                Start-Process (Get-DefaultAppsUri $RouterProgId)
                & $notify "In Settings, click 'Set default' for '$RouterAppName'."
            })
            [void]$menu.Items.Add($fin)
        }
        [void]$menu.Items.Add('-')

        # Settings submenu
        $set = New-Object System.Windows.Forms.ToolStripMenuItem('Settings')
        $map = Get-WebMap
        $found = $null
        foreach ($p in $names) {
            $sub = New-Object System.Windows.Forms.ToolStripMenuItem("Web browser for $p")
            if ($null -eq $found) { $found = @(Get-BrowserProfiles) }
            if (-not $found) {
                $none = New-Object System.Windows.Forms.ToolStripMenuItem('No Chrome or Edge profiles found'); $none.Enabled = $false
                [void]$sub.DropDownItems.Add($none)
            }
            foreach ($bp in $found) {
                $opt = New-Object System.Windows.Forms.ToolStripMenuItem($bp.Label)
                $opt.Tag = @{ For = $p; Choice = $bp }
                $cur = $map[$p]
                $opt.Checked = [bool]($cur -and $cur.Browser -eq $bp.Browser -and $cur.Dir -eq $bp.Dir)
                $opt.add_Click({
                    param($s, $e)
                    try { Set-WebChoice $s.Tag.For $s.Tag.Choice; & $notify "$($s.Tag.For) will open the web in $($s.Tag.Choice.Label)" }
                    catch { & $showError $_.Exception.Message }
                })
                [void]$sub.DropDownItems.Add($opt)
            }
            [void]$set.DropDownItems.Add($sub)
        }
        $after = New-Object System.Windows.Forms.ToolStripMenuItem('Open the web after switching')
        $after.Checked = [bool](Get-Setting 'OpenWebAfterSwitch')
        $after.add_Click({ param($s, $e) Set-Setting 'OpenWebAfterSwitch' (-not $s.Checked); Write-Log "Open web after switching: $(-not $s.Checked)" })
        [void]$set.DropDownItems.Add($after)
        $route = New-Object System.Windows.Forms.ToolStripMenuItem("Open Claude's links in each account's browser")
        $route.Checked = [bool](Get-Setting 'LinkRouter')
        $route.ToolTipText = "Connector sign-ins and other links from Claude open in the browser set for the account Claude is on. Other links aren't affected."
        $route.add_Click({
            param($s, $e)
            try {
                if ($s.Checked) {
                    $m = Disable-LinkRouter
                } else {
                    $ok = Show-Message -Buttons YesNo -Icon Question -Text (
                        "Claude's Connect buttons open your Windows default browser, whichever Claude account it's signed into.`n`nThis sets up a small link router as your default browser. Links from Claude then open in the browser set for the account Claude is on; every other link keeps opening in your usual browser.`n`nWindows only lets you change the default browser yourself, so Settings will open and you'll click 'Set default' once.`n`nTurn it on?")
                    if ($ok -ne 'Yes') { return }
                    $m = Enable-LinkRouter
                }
                Show-Message -Text $m -Icon Information | Out-Null
            } catch { & $showError $_.Exception.Message }
        })
        [void]$set.DropDownItems.Add($route)
        $rstat = New-Object System.Windows.Forms.ToolStripMenuItem("      Status: $(Get-LinkRouterStatusText)")
        $rstat.Enabled = $false
        [void]$set.DropDownItems.Add($rstat)
        $rlog = New-Object System.Windows.Forms.ToolStripMenuItem('View link router log')
        $rlog.Enabled = Test-Path (Join-Path $InstallDir 'router.log')
        $rlog.add_Click({ Start-Process notepad.exe (Join-Path $InstallDir 'router.log') })
        [void]$set.DropDownItems.Add($rlog)
        $warn = New-Object System.Windows.Forms.ToolStripMenuItem('Warn before closing a running Claude Code session')
        $warn.Checked = ([double](Get-Setting 'BusyMinutes') -gt 0)
        $warn.add_Click({ param($s, $e) Set-Setting 'BusyMinutes' $(if ($s.Checked) { 0 } else { 2 }) })
        [void]$set.DropDownItems.Add($warn)
        [void]$set.DropDownItems.Add('-')
        $autoUpd = New-Object System.Windows.Forms.ToolStripMenuItem('Check for updates automatically')
        $autoUpd.Checked = Test-UpdateChecksOn
        $autoUpd.ToolTipText = 'Once a day, look for a newer release on GitHub. Nothing installs without your click.'
        $autoUpd.add_Click({
            param($s, $e)
            Set-Setting 'UpdateSource' $(if ($s.Checked) { 'off' } else { '' })
            Write-Log "Automatic update checks: $(-not $s.Checked)"
        })
        [void]$set.DropDownItems.Add($autoUpd)
        $chk = New-Object System.Windows.Forms.ToolStripMenuItem('Check for updates now')
        $chk.add_Click({ & $checkUpdate $true })
        [void]$set.DropDownItems.Add($chk)
        $dlog = New-Object System.Windows.Forms.ToolStripMenuItem('Detailed logging (for bug reports)')
        $dlog.Checked = [bool](Get-Setting 'DetailedLogging')
        $dlog.ToolTipText = 'Writes extra detail to the log so a problem can be tracked down. Turn it on, make the problem happen again, then use Report a problem. Turn it off afterwards.'
        $dlog.add_Click({
            param($s, $e)
            Set-Setting 'DetailedLogging' (-not $s.Checked)
            Write-Log "Detailed logging: $(-not $s.Checked)"
        })
        [void]$set.DropDownItems.Add($dlog)
        $edit = New-Object System.Windows.Forms.ToolStripMenuItem('Edit settings file (advanced)')
        $edit.add_Click({ Initialize-Settings; Start-Process notepad.exe $ConfigFile })
        [void]$set.DropDownItems.Add($edit)
        [void]$menu.Items.Add($set)

        # Maintenance submenu
        $mnt = New-Object System.Windows.Forms.ToolStripMenuItem('Backups and space')
        $bnow = New-Object System.Windows.Forms.ToolStripMenuItem('Back up saved accounts now')
        $bnow.add_Click({
            $msgs = @()
            foreach ($p in @(Get-ProfileNames)) {
                if ($p -eq (& $getActive)) { continue }
                try { $msgs += Backup-Profile $p $false } catch { $msgs += "${p}: $($_.Exception.Message)" }
            }
            & $notify $(if ($msgs) { $msgs -join "`n" } else { 'Nothing to back up yet.' })
        })
        [void]$mnt.DropDownItems.Add($bnow)
        $rest = New-Object System.Windows.Forms.ToolStripMenuItem('Restore a saved account')
        foreach ($p in $names) {
            $pm = New-Object System.Windows.Forms.ToolStripMenuItem($p)
            $bks = @(Get-Backups $p)
            if ($p -eq $active) { $pm.Enabled = $false; $pm.Text = "$p (in use - switch away first)" }
            elseif (-not $bks) { $pm.Enabled = $false; $pm.Text = "$p (no backups yet)" }
            foreach ($b in $bks) {
                $when = [datetime]::ParseExact($b.Name, 'yyyyMMdd-HHmmss', $null)
                $bi = New-Object System.Windows.Forms.ToolStripMenuItem($when.ToString('ddd MMM d, h:mm tt'))
                $bi.Tag = @{ Name = $p; Stamp = $b.Name; When = $when }
                $bi.add_Click({
                    param($s, $e)
                    $ok = Show-Message -Buttons YesNo -Icon Question -Default Button2 -Text "Restore '$($s.Tag.Name)' from the backup made $($s.Tag.When.ToString('f'))?`n`nIts current saved data is set aside (not deleted). You may need to sign in again if that backup's sign-in has expired."
                    if ($ok -ne 'Yes') { return }
                    try { & $notify (Restore-Profile $s.Tag.Name $s.Tag.Stamp) } catch { & $showError $_.Exception.Message }
                })
                [void]$pm.DropDownItems.Add($bi)
            }
            [void]$rest.DropDownItems.Add($pm)
        }
        [void]$mnt.DropDownItems.Add($rest)
        $obk = New-Object System.Windows.Forms.ToolStripMenuItem('Open backups folder')
        $obk.add_Click({ New-Item -ItemType Directory -Path $BackupsRoot -Force | Out-Null; Start-Process explorer.exe $BackupsRoot })
        [void]$mnt.DropDownItems.Add($obk)
        [void]$mnt.DropDownItems.Add('-')
        $clr = New-Object System.Windows.Forms.ToolStripMenuItem('Free up space (clear caches of accounts not in use)')
        $clr.add_Click({ try { & $notify (Clear-ParkedCaches) } catch { & $showError $_.Exception.Message } })
        [void]$mnt.DropDownItems.Add($clr)
        [void]$menu.Items.Add($mnt)

        $add = New-Object System.Windows.Forms.ToolStripMenuItem('Add an account...')
        $add.add_Click({
            $n = [Microsoft.VisualBasic.Interaction]::InputBox("Name for the new account (e.g. Personal, Client A).`n`nSwitch to it afterwards - Claude will open signed out so you can sign in once.", 'Claude Switcher - add account', '')
            if (-not [string]::IsNullOrWhiteSpace($n)) {
                try { $added = Add-SwitcherProfile $n; & $notify "Added '$added'. Switch to it to sign in." }
                catch { & $showError $_.Exception.Message }
            }
        })
        [void]$menu.Items.Add($add)
        $log = New-Object System.Windows.Forms.ToolStripMenuItem('View log')
        $log.add_Click({ if (Test-Path $LogFile) { Start-Process notepad.exe $LogFile } })
        [void]$menu.Items.Add($log)
        $stat = New-Object System.Windows.Forms.ToolStripMenuItem('Show status...')
        $stat.add_Click({ Show-StatusWindow })
        [void]$menu.Items.Add($stat)
        $rep = New-Object System.Windows.Forms.ToolStripMenuItem('Report a problem...')
        $rep.add_Click({ Show-ReportDialog $notify })
        [void]$menu.Items.Add($rep)
        $rn = New-Object System.Windows.Forms.ToolStripMenuItem("What's new (release notes)")
        $rn.add_Click({
            $f = Join-Path $InstallDir 'RELEASE-NOTES.txt'
            if (Test-Path $f) { Start-Process notepad.exe $f } else { Start-Process $ReleasesPage }
        })
        [void]$menu.Items.Add($rn)
        $quit = New-Object System.Windows.Forms.ToolStripMenuItem('Exit switcher')
        $quit.add_Click({ $ni.Visible = $false; [System.Windows.Forms.Application]::Exit() })
        [void]$menu.Items.Add($quit)
    }

    # Keyboard shortcut: switch to the next account.
    $hkText = "$(Get-Setting 'Hotkey')".Trim()
    if ($hkText) {
        try {
            Initialize-HotkeyType
            $hk = ConvertTo-Hotkey $hkText
            $state.Hotkey = New-Object ClaudeSwitcherHotkey($hk.Mods, $hk.Vk)
            if ($state.Hotkey.Registered) {
                $state.HotkeyText = $hkText
                $state.Hotkey.add_Pressed({
                    & $doSwitch (Get-NextProfile (& $getActive))
                })
                Write-Log "Shortcut $hkText registered"
            } else {
                Write-Log "Shortcut $hkText is taken by another program"
                & $notify "The shortcut $hkText is already used by another program, so it's off. Pick another under Settings > Edit settings file (Hotkey)."
            }
        } catch { Write-Log "Shortcut not set up: $($_.Exception.Message)" }
    }

    # Watch for account changes (from the menu, the shortcut, desktop shortcuts or the command line):
    # update the icon and say which account is now open.
    $timer = New-Object System.Windows.Forms.Timer
    $timer.Interval = 2000
    $timer.add_Tick({
        $a = & $getActive
        if ($a -ne $state.Last) {
            & $setIcon $a
            if ($state.Last -and $a) { & $notify "Now on $a" }
            $state.Last = $a
        }
    })
    $state.Last = & $getActive
    & $setIcon $state.Last
    $timer.Start()

    # Update check: at most once a day. Looks shortly after start, then hourly, and only asks GitHub
    # when the last check was 24+ hours ago (remembered across restarts).
    $updTimer = New-Object System.Windows.Forms.Timer
    $updTimer.Interval = 15000
    $updTimer.add_Tick({
        $updTimer.Interval = 3600 * 1000
        $last = $null
        try { $last = [datetime]::Parse("$(Get-Setting 'LastUpdateCheck')", $null, [Globalization.DateTimeStyles]::RoundtripKind) } catch {}
        if (-not $last -or ((Get-Date) - $last).TotalHours -ge 24) { & $checkUpdate $false }
    })
    $updTimer.Start()

    $ni.ContextMenuStrip = $menu
    $menu.add_Opening({ & $build })
    & $build
    [System.Windows.Forms.Application]::Run()

    $timer.Stop(); $updTimer.Stop()
    if ($state.Hotkey) { $state.Hotkey.Dispose() }
    $ni.Dispose()
    if (-not $state.MutexReleased) { try { $single.ReleaseMutex() } catch {} }
}

# ---- Entry point ----------------------------------------------------------------------------
$mode = $PSCmdlet.ParameterSetName
try {
    # (if/elseif on purpose: a 'switch' statement misbehaves when the script has a $Switch parameter)
    if     ($mode -eq 'Switch')    { Switch-ClaudeProfile $Switch }
    elseif ($mode -eq 'Tray')      { Start-Tray }
    elseif ($mode -eq 'Install')   { Install-Switcher }
    elseif ($mode -eq 'Add')       { $n = Add-SwitcherProfile $AddProfile; Write-Host "Added '$n'. Switch to it to sign in." }
    elseif ($mode -eq 'Uninstall') { Uninstall-Switcher }
    elseif ($mode -eq 'Web')       { Open-ClaudeWeb $WebProfile $Page }
    elseif ($mode -eq 'ListBrowsers') { Show-Browsers }
    elseif ($mode -eq 'Backup')    { Write-Host (Backup-Profile $Backup ([bool]$IfDue)) }
    elseif ($mode -eq 'LinkRouter') {
        if     ($LinkRouter -eq 'on')  { Write-Host (Enable-LinkRouter) }
        elseif ($LinkRouter -eq 'off') { Write-Host (Disable-LinkRouter) }
        else {
            Write-Host "Link routing:    $(Get-LinkRouterStatusText)"
            Write-Host "Default browser: $(Get-DefaultUrlProgId)"
            Write-Host "Everyday:        $(Get-Setting 'EverydayBrowser')"
            if (Test-Path $RouteFile) { Write-Host "`nroute.txt:"; Get-Content $RouteFile | ForEach-Object { Write-Host "  $_" } }
        }
    }
    elseif ($mode -eq 'CheckUpdate') {
        $c = Get-UpdateCandidate
        if ($c) { Write-Host "Version $($c.Version) is available ($($c.From)). Update from the tray menu, or download it from $ReleasesPage" }
        else    { Write-Host "No newer version found$(if (-not (Test-UpdateChecksOn)) { ' (update checks are off)' }). You have $AppVersion." }
    }
    else                           { Show-Diagnose }
} catch {
    Write-Log "ERROR ($mode): $($_.Exception.Message)"
    if ($mode -eq 'Backup' -and $IfDue) { exit 1 }   # background run - log only, no pop-up
    if ($mode -in 'Switch', 'Tray', 'Web' -or $FromInstaller) {
        Add-Type -AssemblyName System.Windows.Forms
        Show-Message -Text $_.Exception.Message -Icon Error | Out-Null
    } else {
        Write-Host ''
        Write-Host $_.Exception.Message -ForegroundColor Red
        Write-Host ''
    }
    exit 1
}
