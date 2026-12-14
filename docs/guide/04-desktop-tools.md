---
title: Desktop tools
description: Install bash, git, make and Docker on the computer you deploy from.
type: tutorial
---

# 4. Desktop tools

Starts from: you have a domain name (chapter 3).
Time: about 20 minutes, plus one Windows restart.
Cost: nothing.

You need a terminal with bash, git, make and Docker.

- **Terminal**: the window where you type commands.
- **Docker**: runs every tool this guide uses in a container (a packaged
  program with everything it needs), so you install nothing else.
- **WSL**: Windows Subsystem for Linux, Microsoft's way to run Linux
  inside Windows. On Windows, this guide runs in WSL.

macOS: not covered.

## Windows: get a Linux terminal

Microsoft's page "Install WSL" needs Windows 10 version 2004 (build
19041) or later, or Windows 11.

1. Start menu, type `PowerShell`, right-click **Windows
   PowerShell** > **Run as administrator**. Run `wsl --install`, then
   restart Windows.
    - **Expect:** it installs Ubuntu, Microsoft's default.
    - **If** it prints the WSL help text instead: WSL is already there.
      Run `wsl --install -d Ubuntu`.

2. Start menu, type `Ubuntu`, open it.
    - **Expect:** the first start unpacks files, then asks for a new user
      name and password. Pick any; `sudo` asks for this password later.
    - Every command from here on, in this guide, runs in this Ubuntu
      window, not in PowerShell.

## Install the tools (Ubuntu, Debian, and WSL)

Other Linux: install git, make, Docker Engine and its compose plugin
with your distribution's packages (Docker lists each distribution at
`docs.docker.com/engine/install`), then go to step 4.

1. `sudo apt update && sudo apt install -y git make curl`
    - **Expect:** ends without an `E:` line.

2. `curl -fsSL https://get.docker.com -o get-docker.sh`, then
   `sudo sh get-docker.sh`
    - This is Docker's install script from Docker's page "Install
      Docker Engine on Ubuntu". Docker says it is not for production;
      here it runs on your own computer, not the server.
    - **Expect:** step 4 shows whether it worked.

3. `sudo usermod -aG docker $USER`, then close the terminal and
   open it again. On Windows, also run `wsl --shutdown` in PowerShell
   before opening Ubuntu again.
    - This lets you run `docker` without `sudo`. Docker's page: "The
      `docker` group grants root-level privileges to the user."

4. `docker compose version`
    - **Expect:** `Docker Compose version` followed by a version number.
    - **If** `permission denied ... docker.sock`: step 3's group is not
      active yet. Close every terminal (Windows: `wsl --shutdown`) and
      try again.
    - **If** `Cannot connect to the Docker daemon`: run
      `sudo systemctl enable --now docker`.

Already use Docker Desktop on Windows? Skip steps 2 and 3. In Docker
Desktop: **Settings** > **Resources** > **WSL Integration**, then
**Apply**. Docker Desktop is free for personal use; companies over 250
employees or $10 million a year pay.

## Check

Run:

`docker run --rm hello-world@sha256:5e22040d441e5fb3aed38368acbe8486b575d7018df38dbdfbc7311fbb2ef3a9`

Expect, among other lines:

```
Hello from Docker!
This message shows that your installation appears to be working correctly.
```

Next: [5. Oracle API key](05-oci-api-key.md). Your own Debian 13 server
instead: [19. Your own server](19-home.md).
