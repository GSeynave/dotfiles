# Windows setup card

Portable setup notes for rebuilding this Windows development desktop. The companion files and scripts in this repository are the source for the terminal, PowerShell, VS Code, and Neovim settings.

For an agent-ready task brief, follow [REBUILD-INSTRUCTIONS.md](REBUILD-INSTRUCTIONS.md).

## Restore order

1. Install Windows App Installer so `winget` is available. Install Git, then clone this repository.
2. Open PowerShell 7 in the repository. Preview the software installs and config restore, then apply them:

   ```powershell
   .\install.ps1 -DryRun
   .\install.ps1
   .\restore.ps1 -DryRun
   .\restore.ps1
   ```

3. Install **PlemolJP Console NF** manually from the official PlemolJP Nerd Font release; it is the font named by Windows Terminal and VS Code settings. The installer also handles JetBrainsMono Nerd Font Mono from `manifest.json`.
4. `install.ps1` installs GlazeWM and Zebar from Winget. `restore.ps1` restores their settings and Tokyo Night pack; start GlazeWM and confirm it launches Zebar.
5. Clone `workspace\agentic-engineering` beside `workspace\dotfiles`. That repository contains the reusable AI agent instructions and skill. Install/sign in to the AI client(s) you use and recreate local integrations and credentials on the new computer; do not copy auth databases or tokens.
6. Open Neovim once while online. Lazy.nvim bootstraps and downloads the plugins pinned in `nvim/lazy-lock.json`.

The installer installs the dependencies described in `manifest.json`; it does not install AI clients, PlemolJP Console NF, Docker Desktop, Node.js, Python, JDKs, or a WSL distribution. Provision those separately if needed. Latest Winget versions can differ from the observed versions.

## What this setup contains

| Area | Captured setup |
| --- | --- |
| Terminal | Windows Terminal + PowerShell 7 (`pwsh`) |
| Prompt and shell | Starship, PSReadLine, zoxide, PSFzf + fzf, eza, lazygit |
| Editor | Neovim + LazyVim; language extras for Docker, Java, JSON, Markdown, Tailwind, TypeScript, and YAML; GCC configured as `CC` for Tree-sitter |
| Search and file tools | ripgrep, fd, jq, Tree-sitter CLI, Yazi |
| IDE | VS Code with Tokyo Night theme and captured terminal/editor settings |
| Window desktop | GlazeWM with Zebar's Tokyo Night `with-glazewm` widget |
| AI workflow | `workspace\agentic-engineering`: project instructions, governance, report templates, roadmap, and `solution-exploration` skill |
| AI clients | Codex and OpenCode were detected on this computer; client accounts and local integrations need separate setup |
| Other development tools | Docker Desktop, Node.js 26.15.0, Python 3.13.17, Temurin JDK 21.0.13 and 25.0.5; WSL is installed but its distribution/status was not captured |

Observed versions at capture: PowerShell 7.7.0, Windows Terminal 1.25.3131.0, Starship 1.28.0, Neovim 0.12.7, Git 2.56.1, VS Code 1.149.0, Python 3.13.17, Node 26.15.0 (captured 2026-12-07); GlazeWM 3.10.1 (observed 2026-12-14). Other installable dependencies and package IDs are listed in `manifest.json`. Zebar's version was not confirmed. These are reference versions, not all version pins.

## Files and config locations

Already captured in this repository:

- `powershell/Microsoft.PowerShell_profile.ps1` — prompt, shell bindings and aliases.
- `windows-terminal/settings.json` — profiles, keybindings, Tokyo Night scheme, font.
- `starship/starship.toml` — prompt styling.
- `nvim/` — authored Neovim config and Lazy.nvim lockfile.
- `vscode/settings.json` — VS Code user settings.
- `glazewm/` and `zebar/` — GlazeWM config and scripts, plus Zebar settings and the Tokyo Night widget pack.
- `manifest.json`, `install.ps1`, `restore.ps1` — dependency inventory, installer, and backed-up/merge-safe config restore.

Keep the AI workflow in its own repository beside dotfiles:

- `workspace\agentic-engineering\AGENTS.md` — project-level AI agent instructions.
- `workspace\agentic-engineering\.agents\skills\solution-exploration\SKILL.md` — reusable discovery skill.
- The companion repository also contains governance, report templates, and roadmap documentation. Clone/copy it separately when rebuilding this setup.

The Messenger toggle expects `fMess-windows-portable.exe` in `%USERPROFILE%\Downloads`; that executable is intentionally not backed up. Review application launch commands on a new Windows account. The Yazi profile derives Git's `file.exe` path from the installed Git command. Do not copy GlazeWM/Zebar error logs, browser/runtime data, or caches as configuration.

## AI setup and account data

The portable AI workflow and instructions live in the sibling `workspace\agentic-engineering` repository, not in this dotfiles repository. Codex and OpenCode clients were also detected on this computer, but their application binaries, local integrations, and login sessions are per-computer setup. Install/sign in to the client(s) you use and recreate local integrations as needed. Never put auth databases, API keys, OAuth tokens, or provider credentials in either repository.

## Not captured / machine-specific

- The Messenger portable executable expected in `%USERPROFILE%\Downloads`.
- AI app preferences, local integrations, and login sessions.
- Neovim plugin downloads and caches (recreated from the lockfile on first launch).
- Personal credentials, command history, app state, and caches.
- Yazi had no authored config found; only runtime state was present.
- Hardware-specific keyboard, monitor, display scaling, and Windows preferences were not inventoried.
- WSL distribution name, version, and exported data were not captured; inspect the source computer with `wsl --list --verbose` before replacing it.

Before moving, commit both repositories to private remotes or copy them securely to removable storage. Keep credentials outside the repos and verify the fonts, GlazeWM hotkeys, Zebar widget, and AI workflow on the destination machine.
