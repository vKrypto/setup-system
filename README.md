# setup-system

Run `bash install.sh` (or `bash setup.sh`) on Ubuntu.

Both installers ask whether to install Docker Desktop. Answer `y` or `yes`
to include Desktop; answer `n`, press Enter, or provide no input to install
only the command-line Docker setup: Engine, CLI, Compose, and Buildx.
The Docker choice also appears when selecting “Install everything”.

You can run the full installer from a root shell without installing sudo.
Docker Desktop is installed system-wide, but should be started from a regular
graphical user session; root uses the system Docker Engine.
