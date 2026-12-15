#!/usr/bin/env bash
# Setup A student setup (Ubuntu on WSL, Docker Engine inside Ubuntu).
# Checks your environment and Docker, clones the course repo, creates your work branch
# and installs the daily helper scripts. Run in Ubuntu, from your Linux home (not /mnt/c):
#   bash student-setup.sh
set -euo pipefail

GH_USER="GhostyRex"
REPO="docker-7-days"
FOLDER="${COURSE_FOLDER:-workbase-api}"
WORKDIR="${COURSE_WORKDIR:-$HOME/projects}"
REPO_URL="${COURSE_REPO_URL:-https://github.com/$GH_USER/$REPO.git}"

say()  { printf '\n==> %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || fail "Missing '$1'. Fix: $2"; }

say "Checking your environment"
grep -qi microsoft /proc/version 2>/dev/null || echo "Note: this does not look like WSL."
case "$PWD" in /mnt/*) fail "Run this from your Linux home (cd ~), not from /mnt/c." ;; esac
need git "sudo apt update && sudo apt install -y git"
need curl "sudo apt install -y curl"
need docker "install Docker Engine, see Module 00, Lecture 3 (Setup A)"

if ! DOCKER_ERR="$(docker info 2>&1 >/dev/null)"; then
  case "$DOCKER_ERR" in
    *"permission denied"*)
      fail "Your user is not allowed to use Docker yet. Fix: sudo usermod -aG docker \"\$USER\", then run 'wsl --shutdown' in PowerShell and open Ubuntu again (Lecture 3, step 7)." ;;
    *)
      fail "Docker is installed but the engine is not running. Try: sudo systemctl start docker. If that fails, Ubuntu needs systemd (Lecture 3, step 2)." ;;
  esac
fi
docker compose version >/dev/null 2>&1 || fail "Docker Compose is missing. Fix: sudo apt install -y docker-compose-plugin"

DOCKER_INFO="$(docker info 2>/dev/null || true)"
case "$DOCKER_INFO" in
  *"Docker Desktop"*)
    echo "Note: this looks like Docker Desktop. This course supports Docker Engine inside Ubuntu (Setup A)"
    echo "      or Docker Desktop used from PowerShell (Setup B), but not a mix. See Lecture 2." ;;
esac

[ -n "$(git config --global user.name || true)" ]  || fail 'Run: git config --global user.name "Your Name"'
[ -n "$(git config --global user.email || true)" ] || fail 'Run: git config --global user.email "you@example.com"'

say "Cloning the course repo into $WORKDIR/$FOLDER"
mkdir -p "$WORKDIR"
cd "$WORKDIR"
[ ! -e "$FOLDER" ] || fail "$WORKDIR/$FOLDER already exists. Nothing was changed."
git clone "$REPO_URL" "$FOLDER" || fail "Could not download the course repository from $REPO_URL. Check your internet connection and try again."

cd "$FOLDER"
git remote rename origin course
git switch -q -c my-work checkpoint-day-00

say "Installing the daily helper scripts into scripts/"
mkdir -p scripts
# These stay on your machine only: Git ignores them, so they never end up in your commits.
printf 'scripts/student-*.sh\nscripts/student-*.ps1\n' >> .git/info/exclude

cat > scripts/student-start-day.sh <<'STUDENT_SCRIPT_EOF'
#!/usr/bin/env bash
# Student: fetch the lesson note for a day and print it.
# Usage: scripts/student-start-day.sh <day 1-7>
set -euo pipefail

fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

N="${1:-}"
[[ "$N" =~ ^[0-9]+$ ]] || fail "Usage: scripts/student-start-day.sh <day 1-7>"
{ [ "$((10#$N))" -ge 1 ] && [ "$((10#$N))" -le 7 ]; } || fail "The course has days 1 to 7."
DAY="$(printf '%02d' "$((10#$N))")"
PREV="$(printf '%02d' "$((10#$N - 1))")"

cd "$(git rev-parse --show-toplevel)"
[ "$(git branch --show-current)" = "my-work" ] || fail "Switch to your work branch first: git switch my-work"

if [ "$((10#$N))" -gt 1 ] && ! git rev-parse -q --verify "refs/tags/day-$PREV-complete" >/dev/null; then
  echo "Note: you have not finished Day $((10#$N - 1)) yet."
  echo "      Finish it with scripts/student-finish-day.sh $((10#$N - 1)), or catch up with scripts/student-catch-up.sh $((10#$N))."
  echo
fi

git fetch course --tags --force --quiet
git checkout "checkpoint-day-$DAY" -- "lessons/day-$DAY.md" 2>/dev/null || fail "Day $DAY is not published yet."
echo "Lesson note: lessons/day-$DAY.md"
echo "----------------------------------------"
cat "lessons/day-$DAY.md"
STUDENT_SCRIPT_EOF

cat > scripts/student-finish-day.sh <<'STUDENT_SCRIPT_EOF'
#!/usr/bin/env bash
# Student: finish a day. Commits your work and tags it day-NN-complete.
# Run the day's capstone checks first (they are at the end of the lesson note).
# Usage: scripts/student-finish-day.sh <day 1-7>
set -euo pipefail

fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

N="${1:-}"
[[ "$N" =~ ^[0-9]+$ ]] || fail "Usage: scripts/student-finish-day.sh <day 1-7>"
{ [ "$((10#$N))" -ge 1 ] && [ "$((10#$N))" -le 7 ]; } || fail "The course has days 1 to 7."
DAY="$(printf '%02d' "$((10#$N))")"

cd "$(git rev-parse --show-toplevel)"
[ "$(git branch --show-current)" = "my-work" ] || fail "Switch to your work branch first: git switch my-work"

echo "Reminder: Day $DAY is complete when every Validate and the capstone in lessons/day-$DAY.md passed."
git add -A
git commit -m "Day $DAY complete" || echo "Nothing new to commit."
git tag -f "day-$DAY-complete"
echo "Day $DAY is complete and tagged day-$DAY-complete."

if git remote | grep -qx origin; then
  git push origin my-work:main
  git push --force origin "day-$DAY-complete"
else
  echo
  echo "Tip: to back this up on your own GitHub, run once:"
  echo "  gh repo create workbase-api --private --source=. --remote=origin"
  echo "Then run this script again."
fi
STUDENT_SCRIPT_EOF

cat > scripts/student-catch-up.sh <<'STUDENT_SCRIPT_EOF'
#!/usr/bin/env bash
# Student: fell behind or got stuck? Reset your work branch to the instructor's state at the START of a day.
# Your current work is saved on a backup branch first, so nothing is lost.
# Usage: scripts/student-catch-up.sh <day 1-7>
set -euo pipefail

fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

N="${1:-}"
[[ "$N" =~ ^[0-9]+$ ]] || fail "Usage: scripts/student-catch-up.sh <day 1-7>"
{ [ "$((10#$N))" -ge 1 ] && [ "$((10#$N))" -le 7 ]; } || fail "The course has days 1 to 7."
PREV="$(printf '%02d' "$((10#$N - 1))")"

cd "$(git rev-parse --show-toplevel)"
[ "$(git branch --show-current)" = "my-work" ] || fail "Switch to your work branch first: git switch my-work"
git fetch course --tags --force --quiet
git rev-parse -q --verify "refs/tags/checkpoint-day-$PREV" >/dev/null || fail "That checkpoint is not published yet."

echo "This resets your code to the start of Day $N (checkpoint-day-$PREV)."
echo "Your current work is saved first on a backup branch."
read -r -p "Type yes to continue: " ANSWER
[ "$ANSWER" = "yes" ] || { echo "Cancelled. Nothing was changed."; exit 0; }

BACKUP="backup-$(date +%Y%m%d-%H%M%S)"
git add -A
git commit -q -m "Save work before catching up" || true
git branch "$BACKUP"
git checkout -q -B my-work "checkpoint-day-$PREV"
echo "Done. Your old work is on branch '$BACKUP'."
echo "Next: scripts/student-start-day.sh $N"
STUDENT_SCRIPT_EOF

cat > scripts/student-check.sh <<'STUDENT_SCRIPT_EOF'
#!/usr/bin/env bash
# Student: the Module 00 capstone. Checks Docker, Git and your project, and prints OK or FAIL for each line.
# Safe to run any time, for example when something stops working.
# Usage: scripts/student-check.sh
FAILS=0
ok()   { printf '[ OK ] %s\n' "$*"; }
bad()  { printf '[FAIL] %s\n' "$*"; FAILS=$((FAILS + 1)); }
note() { printf '[ -- ] %s\n' "$*"; }

echo "Workbase Docker course: setup check"
echo

if grep -qi microsoft /proc/version 2>/dev/null; then ok "Running in Ubuntu on WSL"; else note "Not WSL (fine on a Linux computer)"; fi
case "$PWD" in
  /mnt/*) bad "You are on a Windows drive (/mnt). Work in your Linux home instead: cd ~/projects/workbase-api" ;;
  *) ok "Working in the Linux file system" ;;
esac

if command -v git >/dev/null 2>&1; then
  ok "$(git --version)"
  if [ -n "$(git config --global user.name || true)" ] && [ -n "$(git config --global user.email || true)" ]; then
    ok "Git knows your name and email"
  else
    bad "Git does not know who you are. Run: git config --global user.name \"Your Name\" and git config --global user.email \"you@example.com\""
  fi
else
  bad "git is not installed. Run: sudo apt install -y git"
fi

ENGINE_UP=0
if ! command -v docker >/dev/null 2>&1; then
  bad "The docker command is missing (Module 00, Lecture 3)"
else
  ok "Docker client $(docker version --format '{{.Client.Version}}' 2>/dev/null || true)"
  if DOCKER_ERR="$(docker info 2>&1 >/dev/null)"; then
    ENGINE_UP=1
    ok "Docker engine reachable (server $(docker version --format '{{.Server.Version}}' 2>/dev/null || true))"
    DOCKER_INFO="$(docker info 2>/dev/null || true)"
    case "$DOCKER_INFO" in
      *"Docker Desktop"*) note "This is Docker Desktop. Setup A expects Docker Engine inside Ubuntu (see Lecture 2)" ;;
    esac
  else
    case "$DOCKER_ERR" in
      *"permission denied"*) bad "Permission denied. Add your user to the docker group, then run 'wsl --shutdown' in PowerShell (Lecture 3, step 7)" ;;
      *) bad "Cannot reach the Docker engine. Try: sudo systemctl start docker" ;;
    esac
  fi
  if COMPOSE_VERSION="$(docker compose version --short 2>/dev/null)"; then
    ok "Docker Compose $COMPOSE_VERSION"
  else
    bad "Docker Compose is missing. Run: sudo apt install -y docker-compose-plugin"
  fi
  if [ "$ENGINE_UP" -eq 1 ]; then
    HELLO="$(docker run --rm hello-world 2>&1 || true)"
    case "$HELLO" in
      *"Hello from Docker!"*) ok "A container ran (hello-world)" ;;
      *) bad "hello-world did not run. First lines of the error: $(printf '%s' "$HELLO" | head -n 3)" ;;
    esac
  fi
fi

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || true)"
if [ -z "$ROOT" ]; then
  note "Not inside the project folder, so the project checks were skipped (cd ~/projects/workbase-api)"
else
  cd "$ROOT"
  BRANCH="$(git branch --show-current)"
  if [ "$BRANCH" = "my-work" ]; then ok "On your work branch (my-work)"; else bad "You are on '$BRANCH'. Run: git switch my-work"; fi
  for f in app/main.py alembic.ini .dockerignore .gitattributes requirements.txt; do
    if [ -e "$f" ]; then ok "Found $f"; else bad "Missing $f (the project is not at the expected starting point)"; fi
  done
  if grep -q psycopg2 requirements.txt 2>/dev/null; then ok "requirements.txt has the PostgreSQL driver"; else bad "requirements.txt has no PostgreSQL driver (psycopg2-binary)"; fi
fi

echo
if [ "$FAILS" -eq 0 ]; then
  echo "All checks passed."
else
  echo "$FAILS check(s) failed. Fix the [FAIL] lines above, then run this again."
  exit 1
fi
STUDENT_SCRIPT_EOF

chmod +x scripts/student-*.sh

say "Ready"
echo "Folder:  $WORKDIR/$FOLDER"
echo "Branch:  my-work (all your work goes here)"
echo
echo "Next:    cd $WORKDIR/$FOLDER"
echo "         scripts/student-check.sh        (the Module 00 capstone)"
echo "         scripts/student-start-day.sh 1"
