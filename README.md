# Windows terminal environment backup

See [SETUP-CARD.md](SETUP-CARD.md) for the rebuild checklist and the wider desktop inventory, including GlazeWM/Zebar and AI setup status.
To hand this work to an agent, use [REBUILD-INSTRUCTIONS.md](REBUILD-INSTRUCTIONS.md) as the task brief.

This repository contains a selective backup of the current native Windows development desktop configuration. It preserves the authored settings found on this machine; it does not contain downloaded plugins, caches, credentials, command history, application state, or installers. No original configuration was changed, and no symlinks were created.

## Repository structure

| Repository path | Contents |
| --- | --- |
| `powershell/Microsoft.PowerShell_profile.ps1` | PowerShell 7 profile, including prompt, PSReadLine, zoxide, PSFzf, eza, editor, and Yazi environment setup |
| `windows-terminal/settings.json` | Windows Terminal profiles, keybindings, Tokyo Night scheme, and font choice |
| `starship/starship.toml` | Starship prompt configuration |
| `nvim/` | Neovim entry point, authored Lua configuration/plugin specs, and Lazy.nvim lockfile |
| `vscode/settings.json` | VS Code user settings (the terminal executable is normalized to `pwsh.exe`) |
| `glazewm/` and `zebar/` | GlazeWM config and scripts, Zebar settings, and the Tokyo Night widget pack |
| `manifest.json` | Installed tools, versions, package IDs, and manual requirements observed during capture |
| `install.ps1` | Idempotent Winget, PowerShell module, and VS Code extension installer |
| `restore.ps1` | Idempotent configuration restore with dry-run and pre-restore backups |

## Original configuration locations

- PowerShell 7 profile: `$PROFILE` (currently under `Documents\PowerShell`).
- Windows Terminal: `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState\settings.json`.
- Starship: `%USERPROFILE%\.config\starship.toml`.
- Neovim/LazyVim: `%LOCALAPPDATA%\nvim`.
- GlazeWM: `%USERPROFILE%\.glzr\glazewm\`.
- Zebar: `%USERPROFILE%\.glzr\zebar\`.
- AI workflow instructions/skill: sibling repository `workspace\agentic-engineering`.
- VS Code user settings: `%APPDATA%\Code\User\settings.json`.
- Yazi: `%APPDATA%\yazi\config` or `%USERPROFILE%\.config\yazi`; neither contained configuration. `%APPDATA%\yazi\state` exists but is runtime state and was not copied.

## Install prerequisites

Run from PowerShell 7 in this repository. Preview first; neither command below was run while preparing this repository:

```powershell
.\install.ps1 -DryRun
.\install.ps1
```

`manifest.json` is the installer's dependency source of truth: entries declare their installation type and, as applicable, executable, Winget ID, PowerShell module, font filename pattern, or VS Code extension ID. The installer skips commands already available on PATH (except transient Codex SDK `rg`), and checks Winget's installed-package list before attempting a package install when a command is unavailable. It also skips the font when its Mono file is found, modules already available to PowerShell, and extensions already present. After each successful Winget install it refreshes the current process PATH from the process, user, and machine PATH values. Winget installs the latest package offered by its configured sources; versions in the manifest are observations, not pins. PowerShell modules are installed to `CurrentUser`, and the VS Code extension is installed with the `code` CLI. Failures are summarized and produce a non-zero exit code.

GCC is installed with the verified Winget package `BrechtSanders.WinLibs.POSIX.UCRT`; no MSYS2 step is needed. If Winget or JetBrains font installation is unavailable, install JetBrainsMono Nerd Font Mono manually from a trusted Nerd Fonts release and install the `JetBrainsMonoNerdFontMono-Regular.ttf` file for the current user. Windows Terminal and VS Code also specify PlemolJP Console NF; install that font manually from the official [PlemolJP Nerd Font releases](https://github.com/yuru7/PlemolJP/releases). If PATH updates are not visible after an install, open a new terminal; the script refreshes only its own process environment and cannot update already-running applications.

## Restore

Preview changes, backups, and credential-protection skips first:

```powershell
.\restore.ps1 -DryRun
```

Apply the restore after reviewing the preview:

```powershell
.\restore.ps1
```

Existing files that would change are backed up under `%LOCALAPPDATA%\dotfiles-restore-backups\<timestamp>` before being written; identical files are left untouched. Neovim files are restored individually so unrelated destination files are retained. Windows Terminal and VS Code settings are merged recursively rather than wholesale-replaced. Destination-only settings and keys or string values that match the script's authentication/credential heuristics are preserved, including inside nested objects and arrays; safe sibling fields can still be merged, and array values are additive rather than removed. Plain-text destination files with likely credential/auth assignments or bearer/token-like values are skipped and reported for manual review. Backups stay outside this repository.

Credential detection is heuristic, not a guarantee: arbitrary secrets embedded in unusual formats may not match the key/value patterns. Review target files and the dry-run output before applying a restore. Invalid JSON aborts that file's merge rather than replacing it.

Restore targets are derived from the current account and standard application locations. Run under PowerShell 7 so the profile target is the PowerShell 7 profile. The script supports packaged and unpackaged Windows Terminal locations. A custom VS Code profile is not auto-detected; if you use one, merge into that profile's settings file manually.

## Manual configuration restoration

The `restore.ps1` script performs these steps with backups and safe JSON merges. To restore manually, review the files and `manifest.json`, back up each destination first, then copy the PowerShell profile to the PowerShell 7 `$PROFILE` location, the Windows Terminal settings to its `LocalState\settings.json`, Starship to `%USERPROFILE%\.config\starship.toml`, and the contents of `nvim/` to `%LOCALAPPDATA%\nvim`. Copy `glazewm/` and `zebar/` contents to their corresponding `%USERPROFILE%\.glzr` paths. Merge `vscode/settings.json` into the intended VS Code profile's settings. Its PowerShell terminal profile uses `pwsh.exe` rather than this machine's user-specific absolute path.

Lazy.nvim plugins are not included; on first Neovim startup, Lazy.nvim may download them using the revisions in `nvim/lazy-lock.json`. Yazi has no backed-up config to restore. Create one only if you later choose to customize it.

The profile derives Git's `file.exe` path from the installed Git command, so the Yazi integration can work when Git is installed outside Program Files.

The AI agent instructions, governance, report templates, roadmap, and discovery skill are maintained in the sibling `workspace\agentic-engineering` repository. Restore that repository separately; client installs, account sign-in, and local AI integrations are not part of this dotfiles backup.

## Capture notes

- VS Code had no user keybindings or snippets to back up; profile-specific state, `globalStorage`, `workspaceStorage`, and `History` were intentionally excluded.
- Windows Terminal `state.json` was intentionally excluded.
- Neovim's Lazy.nvim/plugin trees and runtime state were not copied. The starter `lua/plugins/example.lua` is retained as part of the actual authored configuration, despite being a template-style example file.
- Yazi's only discovered data was runtime state; no custom Yazi configuration was retrievable. The PowerShell profile sets Yazi's Git `file.exe` helper dynamically when available.
- The Windows Terminal package version was verified with Winget because the Appx PowerShell module is unsupported in this shell context. See `manifest.json`.
- `rg` resolves first to a Codex SDK copy on this capture host; Winget separately reports the installed ripgrep package as 16.0.0. The installer intentionally does not count the transient SDK copy as satisfying a normal ripgrep installation.
- The Tokyo Night VS Code extension is `enkia.tokyo-night` version 1.1.2. The font file exists, but Winget does not report the font package as installed, so its package release version could not be confirmed.
- `install.ps1` and `restore.ps1` are provided for later use; neither script was executed on the capture machine. Install dependencies are read from `manifest.json`; behavior-specific detection and safe-merge logic remain in the scripts.
