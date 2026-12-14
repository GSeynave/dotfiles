# Agent handoff: rebuild this Windows setup

Use this document as the task brief when installing the setup on another Windows computer. Work on the **destination computer**. Treat the files in this repository as the captured configuration source, and the sibling `workspace\agentic-engineering` repository as the source for the AI workflow instructions and skill.

## Goal

Recreate the user's Windows development environment as closely as the available files and destination hardware allow. Install the listed applications, restore the configs, make the AI workflow available, and report any differences or blocked items. Do not claim completion for items that still need user input, an account sign-in, an external download, or access to the source computer.

## Before changing the destination

1. Read `README.md`, `SETUP-CARD.md`, `manifest.json`, `install.ps1`, and `restore.ps1` in this repository.
2. Locate the sibling `workspace\agentic-engineering` repository. Read its `README.md`, `AGENTS.md`, `GOVERNANCE.md`, and `.agents\skills\solution-exploration\SKILL.md`. Copy or clone it to the same relative workspace location on the destination.
3. Confirm that the destination is Windows and identify the signed-in user, PowerShell 7 availability, Winget availability, and whether this is a fresh or already-used profile. Preserve existing settings using the supplied restore script; do not overwrite user data wholesale.
4. The captured repositories currently have no Git remotes. If they were supplied as folders or an archive, use those supplied copies; do not assume they can be cloned from an online URL.

## Install and restore

1. If needed, install Windows App Installer/Winget and Git, then place this repository at the destination (for example, `%USERPROFILE%\workspace\dotfiles`). Place `agentic-engineering` beside it at `%USERPROFILE%\workspace\agentic-engineering`.
2. In PowerShell 7, preview the package plan and config changes:

   ```powershell
   .\install.ps1 -DryRun
   .\restore.ps1 -DryRun
   ```

3. Review the dry-run output. Then install the dependencies in `manifest.json` and restore the settings:

   ```powershell
   .\install.ps1
   .\restore.ps1
   ```

   The scripts make backups before changing existing files. They use current Winget versions unless a package version is explicitly pinned. Check the output for skipped, failed, or credential-looking destination files and resolve those cases without copying credentials.

4. Install **PlemolJP Console NF** manually from the official release linked in `README.md`; the Windows Terminal and VS Code configs name this font. JetBrainsMono Nerd Font Mono is listed in the install manifest.
5. Open a new PowerShell 7 / Windows Terminal session after installation so PATH and the restored profile take effect. Open Neovim while online so Lazy.nvim can bootstrap and install the pinned plugins.
6. Start GlazeWM. Its captured config starts Zebar and selects the Tokyo Night `with-glazewm` widget. Resolve any launch errors before calling the desktop setup complete.

## Complete the observed development tools

The manifest does not cover every tool observed on the source computer. Check availability and install these as needed, recording the installed versions:

- Docker Desktop
- Node.js (source observation: 26.15.0)
- Python (source observation: 3.13.17)
- Eclipse Temurin JDK 21.0.13 and 25.0.5
- WSL and its Linux distribution

The WSL distribution name, version, and data were not captured. Do not guess which distro or import a substitute. If the source computer is available, inspect it with `wsl --list --verbose` and export any needed distro data before it is retired. Otherwise ask the user which distro to install and whether any existing Linux home/projects need migration. Enabling WSL or installing runtimes may require a reboot or administrator interaction; explain the specific system prompt and let the user handle it when required.

## AI workflow and clients

- Restore `workspace\agentic-engineering` beside dotfiles. Its `AGENTS.md`, governance, roadmap, report templates, and `solution-exploration` skill are the portable AI workflow captured here.
- Codex and OpenCode were detected on the source computer. Client binaries, preferences, plugins/MCP integrations, and login sessions are not backed up by dotfiles. Ask which clients the user wants on the destination if that is not clear, install them through their normal supported channels, and let the user sign in or provide any required one-time codes.
- Never copy or store `.codex\auth.json`, OAuth state, API keys, passwords, browser profiles, or other credentials in either repository. Recreate local integrations without printing secret values.

## Known manual dependency

The GlazeWM `Alt+M` toggle expects `fMess-windows-portable.exe` in `%USERPROFILE%\Downloads`. That executable is not in this repository. Do not fetch an arbitrary copy. If the user still uses Messenger, ask for their trusted installer/source or leave the toggle unavailable and report that limitation.

## Verify and report

After setup, check and report:

- `pwsh`, `wt`, `nvim`, `git`, `starship`, `fzf`, `yazi`, `glazewm`, and `zebar` resolve in a new terminal.
- The PowerShell profile loads without errors; prompt, history completion, navigation, aliases, and editor launch work.
- Windows Terminal uses PowerShell 7 and PlemolJP Console NF; VS Code opens with its captured settings/theme.
- Neovim starts, loads LazyVim, and installs the pinned plugin set.
- GlazeWM loads its config, hotkeys work, and Zebar displays the Tokyo Night widget.
- The `agentic-engineering` files are present at the expected path and the AI clients selected by the user can sign in.
- The versions installed, any source-vs-destination differences, and every item that remains blocked or intentionally skipped.

Do not run commands that publish, commit, or push either repository. Do not report the setup as fully rebuilt while a listed required tool, config, sign-in, or user decision remains outstanding.
