# dotfiles

A plain, tool-agnostic collection of my configuration files. Each tool gets its
own folder. No dotfile manager, no templating engine — just git plus symlinks
(or copies). Pull the repo on any machine and point each tool at its config.

## Layout

```
dotfiles/
├── README.md
├── install.sh                 # sets up a Mac or Linux machine
├── install.ps1                # sets up a Windows PC
├── homebrew/                  # tools for Macs
│   ├── Brewfile
│   └── Brewfile.personal
├── windows/                   # tools for Windows (winget IDs)
│   ├── packages.txt
│   └── packages.personal.txt
├── .gitignore
├── wezterm/
│   └── wezterm.lua
├── git/
│   ├── .gitconfig
│   └── .gitignore_global
├── zsh/
│   └── .zshrc
├── starship/
│   └── starship.toml
└── powershell/
    └── Microsoft.PowerShell_profile.ps1
```

## Where each file lands

| Repo path                                   | macOS / Linux target                              | Windows target                                                        |
| ------------------------------------------- | ------------------------------------------------- | --------------------------------------------------------------------- |
| `wezterm/wezterm.lua`                       | `~/.config/wezterm/wezterm.lua`                   | `%USERPROFILE%\.config\wezterm\wezterm.lua`                           |
| `git/.gitconfig`                            | `~/.gitconfig`                                    | `%USERPROFILE%\.gitconfig`                                            |
| `git/.gitignore_global`                     | `~/.gitignore_global`                             | `%USERPROFILE%\.gitignore_global`                                    |
| `zsh/.zshrc`                                | `~/.zshrc`                                         | n/a                                                                   |
| `starship/starship.toml`                    | `~/.config/starship.toml`                         | `%USERPROFILE%\.config\starship.toml`                                |
| `powershell/Microsoft.PowerShell_profile.ps1` | n/a                                             | `~\Documents\PowerShell\Microsoft.PowerShell_profile.ps1`            |

## Setup

One command links the configs and installs the tools. It is safe to run again:
existing files are backed up to `~/.dotfiles-backup`, and tools you already have
are left alone.

On your own machines add the personal flag, which also installs Tailscale and
herdr. Leave it off on a work machine.

### macOS

```bash
git clone https://github.com/evanwolfe/dotfiles.git ~/dotfiles
~/dotfiles/install.sh --personal
```

### Windows

Turn on Developer Mode first (`start ms-settings:developers`), so Windows allows
symlinks. If `git` is missing, run `winget install Git.Git` and open a new terminal.

```powershell
git clone https://github.com/evanwolfe/dotfiles.git $HOME\dotfiles
powershell -ExecutionPolicy Bypass -File $HOME\dotfiles\install.ps1 -Personal
```

### Linux

Same command as macOS. It links the configs and installs Claude Code (and herdr
with `--personal`). Other tools come from your distro.

On Omarchy it links only the WezTerm config, and leaves Omarchy's own git, shell
and Starship setup alone. Install VS Code and Tailscale from the Omarchy menu.

## Adding a tool

Add a line to `homebrew/Brewfile` (Macs) or `windows/packages.txt` (Windows), push,
then pull and run the setup again on each machine. Tools that don't belong at work
go in the `.personal` file next to it.

## Notes

- **Copy vs. symlink:** symlinks mean edits to the live file show up in `git status`
  automatically. Copies are a snapshot — remember to copy changes *back* into the
  repo before committing.
- **Secrets stay out.** See `.gitignore`. For machine-specific tweaks, keep a
  local, untracked override (e.g. `~/.zshrc.local`) and source it from the tracked
  file.
- **Git settings:** `~/.gitconfig` is a link into this public repo, so
  `git config --global` edits the repo. Put machine or work settings in the local
  file instead: `git config --file ~/.gitconfig.local user.email you@work.example`.
- **One config, all OSes.** `wezterm.lua` branches internally on
  `wezterm.target_triple`, so a single file serves macOS, Windows, and Linux.