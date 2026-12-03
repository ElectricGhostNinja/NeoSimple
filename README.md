# Neo Simple

A plain Emacs 30+ config: vertico/consult/corfu completion, eglot (LSP),
magit, org + org-roam, the noctalia theme, an app launcher, and a
**NEO SIMPLE** start screen with a Doom-style menu.

## Install

```sh
# Back up any existing config first
mv ~/.config/emacs ~/.config/emacs.old 2>/dev/null; mv ~/.emacs.d ~/.emacs.d.old 2>/dev/null

git clone https://github.com/ElectricGhostNinja/NeoSimple.git ~/.config/emacs
emacs
```

The first start downloads every package from GNU ELPA and MELPA
(about 20 seconds), then the start screen appears. Nothing else to run:
`use-package-always-ensure` installs anything missing on every start.

The icon font is also downloaded automatically the first time a window opens.

## Update

```sh
git -C ~/.config/emacs pull
```

Restart Emacs (or `systemctl --user restart emacs` for the daemon).
Packages added to the config install themselves on that restart.
To upgrade packages you already have: `M-x package-upgrade-all`.

## Optional extras (outside Emacs)

Arch / CachyOS package names:

| For | Install |
| --- | --- |
| Main font (falls back to DejaVu Sans Mono) | `pacman -S ttf-jetbrains-mono-nerd` |
| LSP servers | `pyright clang rust-analyzer gopls lua-language-server zls` as needed |
| Tree-sitter grammars | Emacs offers to install them when you open a file |
| Mail (mu4e) | `pacman -S isync msmtp`, `paru -S mu`, plus your own `init-mail.el` (kept out of the repo) |
| Daemon | `systemctl --user enable --now emacs` |
| App launcher | `ln -s ~/.config/emacs/emacs-launcher ~/.local/bin/` and bind it to a hotkey |

## Keys

| Key | Does |
| --- | --- |
| Start screen `r p n a m g c` | Recent files, project, note, agenda, mail, git, config |
| `C-c n f` / `C-c n d` | Find note / today's daily note |
| `C-c a` / `C-c c` | Agenda / capture |
| `C-c m` | Mail |
| `C-x g` | Magit |
| `M-x my/splash` | Show the start screen again |

Personal state (history, recent files, the org-roam database, installed
packages) is git-ignored, so `git pull` never conflicts with it.
