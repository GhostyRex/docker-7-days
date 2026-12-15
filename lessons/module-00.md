# Module 00: Start here

Lecture 1 uses the overview deck, `Docker-in-7-Days-overview.pptx`. Lectures 2 to 5 and the capstone are below. Every command here is the one a student types.

If the overview deck is not available yet, skip Lecture 1 and start at Lecture 2. Come back to Lecture 1 when the deck is ready; the later lectures do not depend on it.

**This course supports two setups on Windows.** You choose one in Lecture 2 and follow only its lectures:

| | Setup A | Setup B |
| --- | --- | --- |
| Where you type | Ubuntu terminal (bash) | Windows PowerShell |
| Docker is | Docker Engine, installed inside Ubuntu on WSL | Docker Desktop, installed on Windows |
| Your lecture | Lecture 3 | Lecture 4 |

Code blocks marked `bash` are for Setup A. Blocks marked `powershell` are for Setup B. The Docker commands themselves are the same on both. From Day 1 on, a block is shown once when it is identical on both setups, and twice only when the shell matters.

**How every lecture ends.** Each lecture finishes with a working state and one new concept, and proves it:

1. **Validate**: commands you run, and the exact result you must see.
2. **End of lecture**: the working version you now have, and the new concept you learned.
3. **Recap** and **Try it**.

**How every module ends.** Each module finishes with a **capstone**: one check that proves everything from the module together. The Module 00 capstone is at the bottom of this note.

---

## Lecture 1: Course overview, and what you should know first (about 11 min)

This lecture is the overview deck. It covers:

- **What you will build.** You take Workbase, the API from *FastAPI in 14 Days*, and put it in containers. By Day 7, one command starts the API and its PostgreSQL database, builds the database structure, keeps the data when containers are recreated, and you can back the data up and restore it.
- **How the days work.** Seven days of about two hours. Every lecture ends with something that works, and every day ends with a capstone.
- **What you should know first.** You do not need to know Docker. You do need the items in the check below.
- **What changes from the FastAPI course.** The app now runs in containers, so you do **not** need Python on your computer. Everything runs through Docker.
- **The two setups.** Setup A (Ubuntu on WSL) and Setup B (Docker Desktop on Windows). You choose next lecture.

**Validate** (a self-check, no commands). Answer yes or no:

1. I finished *FastAPI in 14 Days*, or I have the Workbase project and understand what it does.
2. I can open a terminal, move between folders (`cd`) and list files (`ls` or `dir`).
3. I know what `git clone`, `git commit` and a Git tag are, at a basic level.
4. My computer runs Windows 10 or Windows 11 and has at least 8 GB of RAM.
5. I have about 10 GB of free disk space. Docker images and volumes add up.

Expected: five yes answers. If you answered no to 2 or 3, spend an hour on a Git and command-line basics course first. If you answered no to 4, Docker will be slow or will not run.

**End of lecture**

- **Working version:** nothing to run yet. You know what the finished project is: Workbase and PostgreSQL started with one command.
- **New concept:** a container is how you ship an app together with everything it needs, so it runs the same everywhere. Day 1 explains this properly.

**Recap**
1. What will you have at the end of Day 7?
2. Why do you not need Python on your computer in this course?

**Try it:** open your finished FastAPI project and list, on paper, five things the app needs in order to run (Python version, packages, a database, settings, a secret). A container has to provide all of them.

---

## Lecture 2: Choose your setup: Ubuntu in WSL, or Docker Desktop on Windows (about 6 min)

Docker has two parts. The **client** is the `docker` command you type. The **engine** (also called the daemon) is a background service that actually builds images and runs containers. The client only sends requests to the engine.

The two setups differ in where the engine lives:

- **Setup A**: Docker Engine is installed inside your Ubuntu (WSL). It is the same engine that servers run. You type in the Ubuntu terminal.
- **Setup B**: Docker Desktop is a Windows application that runs the engine in a managed Linux environment for you. You type in PowerShell.

Containers in this course are **Linux containers** on both setups, so the app behaves the same.

| Question | Setup A | Setup B |
| --- | --- | --- |
| Which shell do I use? | bash in Ubuntu | PowerShell |
| Do I need a graphical app? | No | Docker Desktop has a window, and you start it before you work |
| Licence | Docker Engine is not covered by the Docker Desktop licence terms | Docker Desktop is free for personal use, education, and small businesses (under 250 employees and under 10 million USD revenue). Larger companies need a paid plan |
| Choose it if | You did the FastAPI course in WSL, or you work at a large company | You prefer Windows tools and a dashboard, and you are a student, a hobbyist or at a small company |

Licence terms can change, so read the current ones on Docker's website before you install Docker Desktop for work.

**The one rule: choose one setup, never both.** Docker Desktop and a Docker Engine installed inside Ubuntu on the same computer conflict. If Docker Desktop is already installed on your computer, choose **Setup B**.

**Check your Windows.** Open **PowerShell**:

```powershell
wsl --version
```

The first line looks like `WSL version: 2.x.y.z`. You need **2.1.5 or newer**. If the command is not recognised, or the number is lower, update it:

```powershell
wsl --update
```

Then run `wsl --version` again.

Also check that virtualization is on: press `Ctrl+Shift+Esc`, open **Performance**, click **CPU**, and look for **Virtualization: Enabled**. If it says Disabled, turn on virtualization (Intel VT-x or AMD-V, often called SVM) in your computer's BIOS/UEFI settings. How to get there depends on the manufacturer; search for your model name and "enable virtualization".

**Validate**
```powershell
wsl --version
```
Expected: `WSL version:` followed by 2.1.5 or higher. Task Manager shows **Virtualization: Enabled**. Write down your choice: **Setup A** or **Setup B**.

**End of lecture**

- **Working version:** a Windows computer that meets the requirements, and a decision.
- **New concept:** Docker is a client plus an engine, and the engine can live inside Ubuntu or inside Docker Desktop.

**Recap**
1. Which part of Docker do you type commands into, and which part runs the containers?
2. Why must you pick only one setup?

**Try it:** search the Start menu for "Docker Desktop". If it is installed, which setup does that decide for you?

---

## Lecture 3: Setup A: Docker Engine in Ubuntu (WSL) (about 14 min)

**Do this lecture only if you chose Setup A.** Setup B students skip to Lecture 4.

All commands run in the **Ubuntu** terminal unless the step says PowerShell. The course is written for Ubuntu 24.04. If you do not have Ubuntu on WSL yet, open PowerShell and run `wsl --install -d Ubuntu-24.04`, restart if asked, open **Ubuntu 24.04** from the Start menu and create a username and password.

**Step 1. Go home.** Always work in your Linux home folder, never in `/mnt/c`:

```bash
cd ~
lsb_release -ds
```

Expected: a line starting with `Ubuntu 24.04` (or another current Ubuntu LTS).

**Step 2. Check that systemd is running.** Docker runs as a systemd service, so Ubuntu on WSL needs systemd. Recent installs have it on already.

```bash
ps -p 1 -o comm=
```

Expected: `systemd`. If it prints `init`, turn systemd on. First look at the file, because it may already exist:

```bash
cat /etc/wsl.conf
```

If it says `No such file or directory`, create it:

```bash
sudo tee /etc/wsl.conf > /dev/null <<'EOF'
[boot]
systemd=true
EOF
```

If the file already exists, open it with `sudo nano /etc/wsl.conf` and make sure it contains the two lines `[boot]` and `systemd=true` (add them, do not delete other lines). Then restart Ubuntu: close the terminal, run this in **PowerShell**, and open Ubuntu again:

```powershell
wsl --shutdown
```

Run `ps -p 1 -o comm=` again. It must print `systemd` before you continue.

**Step 3. Remove packages that conflict with Docker's.** Ubuntu ships unofficial Docker packages that clash with the official ones. This is safe on a fresh Ubuntu (apt may say none are installed):

```bash
sudo apt remove $(dpkg --get-selections docker.io docker-compose docker-compose-v2 docker-doc docker-buildx podman-docker containerd runc | cut -f1)
```

**Step 4. Add Docker's official package repository.**

```bash
sudo apt update
sudo apt install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF

sudo apt update
```

Check the file Docker's repository was written correctly: the `Suites:` line must show your Ubuntu name (for example `noble`), not an empty value.

```bash
cat /etc/apt/sources.list.d/docker.sources
```

**Step 5. Install Docker.** This installs the engine, the `docker` command, and the Compose and Buildx plugins:

```bash
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

**Step 6. Check that the engine is running.**

```bash
systemctl is-active docker
sudo docker run --rm hello-world
```

Expected: `active`, then a message that begins `Hello from Docker!`. Note that you needed `sudo`. The next step removes that.

**Step 7. Let your user run Docker without `sudo`.** The engine listens on a socket that only root and the `docker` group may use. Add yourself to that group:

```bash
sudo usermod -aG docker "$USER"
```

The group change only applies to new sessions. Close Ubuntu, run this in **PowerShell**, and open Ubuntu again:

```powershell
wsl --shutdown
```

A word of caution: being in the `docker` group is effectively root access on that Ubuntu. That is fine on your own learning computer, and it is how Docker is normally used on a developer machine.

**Validate** (in Ubuntu, with no `sudo`)
```bash
id -nG | tr ' ' '\n' | grep -x docker
docker version --format '{{.Client.Version}} / {{.Server.Version}}'
docker compose version
docker run --rm hello-world
docker info --format '{{.OperatingSystem}}'
docker context ls
```
Expected:
- The first command prints `docker`.
- Two version numbers separated by ` / `: the client and the server.
- `Docker Compose version v2.` followed by numbers.
- `Hello from Docker!` and a short explanation of what just happened.
- A line beginning `Ubuntu 24.04`: the engine is running on Ubuntu itself.
- One context named `default` (marked with `*`) whose endpoint is `unix:///var/run/docker.sock`.

**If something fails**

| Message | Meaning and fix |
| --- | --- |
| `permission denied while trying to connect to the Docker daemon socket` | You are not in the `docker` group in this session. Do Step 7, including `wsl --shutdown` |
| `Cannot connect to the Docker daemon ... Is the docker daemon running?` | The engine is stopped. Run `sudo systemctl start docker`. If it will not start, check Step 2 |
| `Unable to locate package docker-ce` | The repository step failed. Run `cat /etc/apt/sources.list.d/docker.sources` and repeat Step 4. Docker supports current Ubuntu LTS releases only |
| The word "Docker Desktop" appears in an error or in the Validate output | You have both setups. Go back to Lecture 2: choose Setup B, or switch Docker Desktop's WSL integration off for Ubuntu |

**End of lecture**

- **Working version:** Docker Engine runs in your Ubuntu, starts automatically with it, and you use it without `sudo`.
- **New concept:** the engine is a service, and the `docker` command talks to it through a socket. Permission to use that socket is what the `docker` group controls.

**Recap**
1. What does the `docker` command do, and what does `dockerd` (the engine) do?
2. Why did `hello-world` need `sudo` in Step 6 but not in Validate?

**Try it:** run `docker run --rm hello-world` twice and compare. The second run is faster. Why? (Hint: read the first lines of the first run's output.)

---

## Lecture 4: Setup B: Docker Desktop on Windows (PowerShell) (about 12 min)

**Do this lecture only if you chose Setup B.** Setup A students skip to Lecture 5.

All commands run in **Windows PowerShell**, not as Administrator.

**Step 1. Remove any Docker Engine inside Ubuntu.** Skip this if you never installed Docker inside Ubuntu. If you did (for example by trying Setup A first), remove it, because it conflicts with Docker Desktop. In your Ubuntu terminal:

```bash
sudo apt purge -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin docker-ce-rootless-extras
```

**Step 2. Install Git for Windows** if `git --version` does not work in PowerShell:

```powershell
git --version
winget install --id Git.Git -e
```

Close PowerShell and open a new window after installing. Then tell Git who you are (use your real name and email):

```powershell
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

**Step 3. Install Docker Desktop.** Download **Docker Desktop for Windows** from the Docker website (`docs.docker.com/desktop/setup/install/windows-install/`) and run the installer. On the configuration page keep **Use WSL 2 instead of Hyper-V** selected. Accept the licence only if it applies to you: personal use, education and small businesses are free, larger companies need a paid plan (see Lecture 2). Restart Windows if the installer asks.

**Step 4. Start it, and wait.** Start **Docker Desktop** from the Start menu. The first start takes a minute or two. Wait until Docker Desktop says the engine is running. If it asks you to sign in, you can use a free personal account.

**Step 5. Check the engine setting.** In Docker Desktop open **Settings**, then **General**. If you see **Use the WSL 2 based engine**, it must be ticked (on most computers it is already on and not shown). Do not pick the beta backend called Docker VMM: it changes how folders can be shared, and this course does not use it.

**Step 6. Allow your own scripts to run.** Windows blocks PowerShell scripts by default. The course helper scripts are yours, so allow local scripts for your user only (no administrator needed):

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

Answer `Y` if it asks.

**Validate** (in PowerShell)
```powershell
git --version
docker version --format '{{.Client.Version}} / {{.Server.Version}}'
docker compose version
docker run --rm hello-world
docker info --format '{{.OperatingSystem}}'
docker context ls
Get-ExecutionPolicy -Scope CurrentUser
```
Expected:
- A line starting `git version`.
- Two version numbers separated by ` / `: the client and the server.
- `Docker Compose version v2.` followed by numbers.
- `Hello from Docker!` and a short explanation.
- `Docker Desktop`.
- One context marked with `*`, named `desktop-linux` (on older versions it is `default`).
- `RemoteSigned`.

**If something fails**

| Message | Meaning and fix |
| --- | --- |
| `docker : The term 'docker' is not recognized` | Open a **new** PowerShell window. If it still fails, Docker Desktop did not finish installing: restart Windows and start Docker Desktop |
| `error during connect ... The system cannot find the file specified` or `failed to connect to the docker API` | Docker Desktop is not running yet. Start it and wait until it says the engine is running |
| Docker Desktop says WSL 2 is missing or virtualization is disabled | Run `wsl --update` in PowerShell, then check Task Manager for **Virtualization: Enabled** (Lecture 2) |
| `running scripts is disabled on this system` | Repeat Step 6. If your computer's policy overrides it, run scripts with `powershell -ExecutionPolicy Bypass -File .\scripts\NAME.ps1` instead |

**End of lecture**

- **Working version:** Docker Desktop is running, `docker` and `docker compose` work in PowerShell, Git is installed, and local scripts can run.
- **New concept:** Docker Desktop is the same engine, started and managed for you inside a Linux environment, with the `docker` command on Windows talking to it. A Docker *context* names which engine the command talks to.

**Recap**
1. What must be running before any `docker` command works in Setup B?
2. What does `docker context ls` tell you?

**Try it:** quit Docker Desktop from the tray icon, run `docker version` and read the error. Start Docker Desktop again and wait until `docker version` shows a server. You will recognise this error from now on.

---

## Lecture 5: Get the project and learn the daily routine (about 8 min)

Every student follows the same routine, on both setups. The setup script downloads the course project, creates your own work branch called `my-work`, and installs the helper scripts for you.

The project you get is Workbase, the finished API from *FastAPI in 14 Days*, prepared for this course: it already includes the PostgreSQL driver, a `.dockerignore` file that keeps secrets out of your images, and a `.gitattributes` file that keeps line endings correct on Windows. You do not run it yet. It first runs in a container on Day 2.

**Setup A** (Ubuntu):

```bash
cd ~
curl -fsSLO https://raw.githubusercontent.com/GhostyRex/docker-7-days/main/scripts/student-setup.sh
bash student-setup.sh
```

The project lands in `~/projects/workbase-api`.

**Setup B** (PowerShell):

```powershell
cd $HOME
curl.exe -fsSLO https://raw.githubusercontent.com/GhostyRex/docker-7-days/main/scripts/student-setup.ps1
powershell -ExecutionPolicy Bypass -File .\student-setup.ps1
```

Type `curl.exe`, not `curl`: in PowerShell, `curl` is a different command. The project lands in `$HOME\projects\workbase-api`. Do not move it into OneDrive, Desktop or Documents if those are synced: sync locks files and slows Docker down.

**The daily routine**, for day `N` (1 to 7):

```bash
cd ~/projects/workbase-api
scripts/student-start-day.sh N      # shows today's lesson note
# ... follow the lectures, run each Validate, do the day's capstone ...
scripts/student-finish-day.sh N     # saves your work and tags it day-NN-complete
```

```powershell
cd $HOME\projects\workbase-api
.\scripts\student-start-day.ps1 N
# ... follow the lectures, run each Validate, do the day's capstone ...
.\scripts\student-finish-day.ps1 N
```

Stuck, or fell behind? This saves your work on a backup branch and resets you to the start of day `N`:

```bash
scripts/student-catch-up.sh N
```

```powershell
.\scripts\student-catch-up.ps1 N
```

**How the checkpoints work.** A Git *tag* is a named save point. The instructor's tags are `checkpoint-day-00` to `checkpoint-day-07`. Yours are `day-01-complete` and so on. `checkpoint-day-00` is where you start today, and `student-catch-up` can always return you to one of them.

**Validate** (inside `~/projects/workbase-api`)

Setup A:
```bash
git branch --show-current
git tag --list 'checkpoint-day-*'
ls -a
grep psycopg2 requirements.txt
```

Setup B:
```powershell
git branch --show-current
git tag --list "checkpoint-day-*"
Get-ChildItem -Force
Select-String psycopg2 requirements.txt
```

Expected:
- `my-work`.
- A list that includes `checkpoint-day-00` (and more as days are published).
- The folders `app`, `alembic`, `lessons` and `scripts`, and the files `requirements.txt`, `.dockerignore` and `.gitattributes`.
- A line `psycopg2-binary==2.9.13`.

**End of lecture**

- **Working version:** the Workbase project on your computer, on your own branch at the starting checkpoint, with the helper scripts installed.
- **New concept:** tags as checkpoints: the project is saved at known points that you can return to at any time.

**Recap**
1. Which branch do you work on, and which remote name does the course repository have?
2. How do you return to the start of a day without losing your work?

**Try it:** run `git tag --list` and `git branch`. Which tag is your branch based on?

---

## Module 00 capstone: check your whole setup

The capstone proves everything from this module together: your chosen setup, Docker, Git, and the project. It is one command, and you can run it again any time something stops working. When you ask for help, paste its output.

```bash
cd ~/projects/workbase-api
scripts/student-check.sh
```

```powershell
cd $HOME\projects\workbase-api
.\scripts\student-check.ps1
```

It checks, in order: where you are working, Git and your identity, the Docker client, the engine, Compose, a real container (`hello-world`), your branch, and the project files.

Expected, on a good setup, every line starts with `[ OK ]` (or `[ -- ]` for a note) and the last line is:

```text
All checks passed.
```

A failing line starts with `[FAIL]` and says what to fix. Fix it and run the check again.

**Capstone challenge: break it, read it, fix it.** Production problems rarely announce themselves, so practise reading this one.

Setup A: stop the engine and run the check. Stopping the service alone is not enough, because the socket restarts it:

```bash
sudo systemctl stop docker.socket docker
scripts/student-check.sh
sudo systemctl start docker
scripts/student-check.sh
```

Setup B: quit Docker Desktop from the tray icon, run `.\scripts\student-check.ps1`, then start Docker Desktop, wait for the engine, and run it again.

Expected: the first run fails with a line saying the Docker engine cannot be reached, and the second run passes.

**Done when (the Module 00 requirements)**

- You chose exactly one setup (A or B) and did only its lecture
- `docker run --rm hello-world` works (without `sudo` on Setup A)
- `docker compose version` prints version 2
- The project is in `~/projects/workbase-api` (A) or `$HOME\projects\workbase-api` (B), outside OneDrive
- You are on the `my-work` branch
- The capstone check ends with `All checks passed.`
- You ran the capstone challenge and saw it fail and then pass

When everything is green, start Day 1 with `scripts/student-start-day.sh 1` (Setup A) or `.\scripts\student-start-day.ps1 1` (Setup B).
