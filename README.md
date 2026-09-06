# setup-system

## Quickstart

```bash
git clone https://github.com/vKrypto/setup-system.git
cd setup-system
bash install.sh
```

Run `bash install.sh` (or `bash setup.sh`) on Ubuntu.

Both installers ask whether to install Docker Desktop. Answer `y` or `yes`
to include Desktop; answer `n`, press Enter, or provide no input to install
only the command-line Docker setup: Engine, CLI, Compose, and Buildx.
The Docker choice also appears when selecting “Install everything”.

You can run the full installer from a root shell without installing sudo.
Docker Desktop is installed system-wide, but should be started from a regular
graphical user session; root uses the system Docker Engine.

## Apps (`install.sh`)

`install.sh` can also install these desktop apps, each via its own
`scripts/*.sh` and each idempotent (skipped if already installed):

- **VS Code** (`scripts/vscode.sh`) — Microsoft's apt repo; stays current via `apt upgrade`.
- **Google Chrome** (`scripts/chrome.sh`) — Google's official stable `.deb`, amd64 only.
- **Postman** (`scripts/postman.sh`) — latest tarball from `dl.pstmn.io`, extracted to `/opt/Postman`.
- **LibreOffice** (`scripts/libreoffice.sh`) — adds `ppa:libreoffice/ppa` for the newest release on amd64; falls back to the distro package elsewhere.
- **ChatGPT desktop / Codex** (`scripts/codex.sh`) — OpenAI's `chatgpt_amd64.deb`, amd64 only.
- **Claude Desktop** (`scripts/claude_desktop.sh`) — Anthropic doesn't publish a first-party apt repo for direct scripted installs, so this adds the [claude-desktop-debian](https://github.com/aaddrick/claude-desktop-debian) project's apt mirror (package `claude-desktop-unofficial`), which repackages Anthropic's official `.deb` byte-for-byte and adds a small Linux launcher.
- **Status bar system monitor** (`scripts/status_bar.sh`) — installs `lm-sensors` (auto-detected via `sensors-detect --auto`) plus `gnome-shell-extension-manager`, and installs+enables the [Vitals](https://github.com/corecoding/Vitals) GNOME Shell extension (RAM, CPU, temperature, network, etc. in the top panel). Only runs under an active GNOME Shell desktop session — it's skipped with a message on headless servers or other desktop environments, where `lm-sensors` is still installed so `sensors` works from the CLI.

- **Git config** (`scripts/git_config.sh`) — sets global `git config`: `user.name`/`user.email` (prompted for upfront during the "Choose what to install" step, before install begins — left blank keeps whatever's already configured), `credential.helper store` (saves credentials in plaintext at `~/.git-credentials`, protected only by file permissions), `init.defaultBranch main`, `pull.rebase false`, `core.editor nano`, `color.ui auto`.

`scripts/python.sh` installs the latest Python 3 via `pyenv` and sets it as
global, and also builds Python 3.6.x alongside it (available via
`pyenv versions` / `pyenv local`/`shell`) — 3.6 is EOL and its build is
best-effort, so a failure there is logged as a warning rather than aborting
the install.
