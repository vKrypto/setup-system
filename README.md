# setup-system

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

`scripts/python.sh` installs the latest Python 3 via `pyenv` and sets it as
global, and also builds Python 3.6.x alongside it (available via
`pyenv versions` / `pyenv local`/`shell`) — 3.6 is EOL and its build is
best-effort, so a failure there is logged as a warning rather than aborting
the install.
