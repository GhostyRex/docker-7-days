# Setup B student setup (Docker Desktop on Windows, used from PowerShell).
# Checks your environment and Docker, clones the course repo, creates your work branch
# and installs the daily helper scripts. Run in Windows PowerShell (not as Administrator):
#   powershell -ExecutionPolicy Bypass -File .\scripts\student-setup.ps1
# Keep this file ASCII only: Windows PowerShell 5.1 misreads other characters.

$GhUser = "GhostyRex"
$Repo = "docker-7-days"
$Folder = if ($env:COURSE_FOLDER) { $env:COURSE_FOLDER } else { "workbase-api" }
$WorkDir = if ($env:COURSE_WORKDIR) { $env:COURSE_WORKDIR } else { Join-Path $HOME "projects" }
$RepoUrl = if ($env:COURSE_REPO_URL) { $env:COURSE_REPO_URL } else { "https://github.com/$GhUser/$Repo.git" }

function Say($m)  { Write-Host ""; Write-Host "==> $m" }
function Fail($m) { Write-Host "ERROR: $m" -ForegroundColor Red; exit 1 }

Say "Checking your environment"
if ($WorkDir -match "OneDrive") { Fail "Do not keep the project inside OneDrive (it locks files and slows Docker). Use the default folder, $HOME\projects." }

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Fail "Missing 'git'. Fix: winget install --id Git.Git -e   (then open a new PowerShell window)"
}
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Fail "Missing 'docker'. Install Docker Desktop (Module 00, Lecture 4), then open a new PowerShell window."
}
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Fail "Docker Desktop is not running. Start it from the Start menu, wait until it says 'Engine running', then run this again."
}
docker compose version *> $null
if ($LASTEXITCODE -ne 0) { Fail "Docker Compose is missing. Update Docker Desktop to the latest version." }

$gitName = git config --global user.name
$gitEmail = git config --global user.email
if (-not $gitName)  { Fail 'Run: git config --global user.name "Your Name"' }
if (-not $gitEmail) { Fail 'Run: git config --global user.email "you@example.com"' }

Say "Cloning the course repo into $WorkDir\$Folder"
New-Item -ItemType Directory -Force -Path $WorkDir | Out-Null
Set-Location $WorkDir
if (Test-Path $Folder) { Fail "$WorkDir\$Folder already exists. Nothing was changed." }
git clone -q $RepoUrl $Folder
if ($LASTEXITCODE -ne 0) { Fail "Could not download the course repository from $RepoUrl. Check your internet connection and try again." }

Set-Location $Folder
git remote rename origin course
git switch -q -c my-work checkpoint-day-00
if ($LASTEXITCODE -ne 0) { Fail "Could not find the starting checkpoint (checkpoint-day-00) in the course repository." }

Say "Installing the daily helper scripts into scripts\"
New-Item -ItemType Directory -Force -Path "scripts" | Out-Null
# These stay on your computer only: Git ignores them, so they never end up in your commits.
Add-Content -Path ".git\info\exclude" -Value "scripts/student-*.sh"
Add-Content -Path ".git\info\exclude" -Value "scripts/student-*.ps1"

$startDay = @'
# Student: fetch the lesson note for a day and print it.
# Usage: .\scripts\student-start-day.ps1 <day 1-7>
param([Parameter(Mandatory = $true)][int]$Day)
function Fail($m) { Write-Host "ERROR: $m" -ForegroundColor Red; exit 1 }

if ($Day -lt 1 -or $Day -gt 7) { Fail "The course has days 1 to 7." }
$dd = "{0:D2}" -f $Day
$pd = "{0:D2}" -f ($Day - 1)

Set-Location (git rev-parse --show-toplevel)
if ((git branch --show-current) -ne "my-work") { Fail "Switch to your work branch first: git switch my-work" }

if ($Day -gt 1) {
    git rev-parse -q --verify "refs/tags/day-$pd-complete" *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Note: you have not finished Day $($Day - 1) yet."
        Write-Host "      Finish it with .\scripts\student-finish-day.ps1 $($Day - 1), or catch up with .\scripts\student-catch-up.ps1 $Day."
        Write-Host ""
    }
}

git fetch course --tags --force --quiet
git checkout "checkpoint-day-$dd" -- "lessons/day-$dd.md" 2>$null
if ($LASTEXITCODE -ne 0) { Fail "Day $Day is not published yet." }
Write-Host "Lesson note: lessons\day-$dd.md"
Write-Host "----------------------------------------"
Get-Content "lessons/day-$dd.md"
'@

$finishDay = @'
# Student: finish a day. Commits your work and tags it day-NN-complete.
# Run the day's capstone checks first (they are at the end of the lesson note).
# Usage: .\scripts\student-finish-day.ps1 <day 1-7>
param([Parameter(Mandatory = $true)][int]$Day)
function Fail($m) { Write-Host "ERROR: $m" -ForegroundColor Red; exit 1 }

if ($Day -lt 1 -or $Day -gt 7) { Fail "The course has days 1 to 7." }
$dd = "{0:D2}" -f $Day

Set-Location (git rev-parse --show-toplevel)
if ((git branch --show-current) -ne "my-work") { Fail "Switch to your work branch first: git switch my-work" }

Write-Host "Reminder: Day $dd is complete when every Validate and the capstone in lessons\day-$dd.md passed."
git add -A
git commit -m "Day $dd complete"
if ($LASTEXITCODE -ne 0) { Write-Host "Nothing new to commit." }
git tag -f "day-$dd-complete"
Write-Host "Day $dd is complete and tagged day-$dd-complete."

if ((git remote) -contains "origin") {
    git push origin my-work:main
    git push --force origin "day-$dd-complete"
} else {
    Write-Host ""
    Write-Host "Tip: to back this up on your own GitHub, run once:"
    Write-Host "  gh repo create workbase-api --private --source=. --remote=origin"
    Write-Host "Then run this script again."
}
'@

$catchUp = @'
# Student: fell behind or got stuck? Reset your work branch to the instructor's state at the START of a day.
# Your current work is saved on a backup branch first, so nothing is lost.
# Usage: .\scripts\student-catch-up.ps1 <day 1-7>
param([Parameter(Mandatory = $true)][int]$Day)
function Fail($m) { Write-Host "ERROR: $m" -ForegroundColor Red; exit 1 }

if ($Day -lt 1 -or $Day -gt 7) { Fail "The course has days 1 to 7." }
$pd = "{0:D2}" -f ($Day - 1)

Set-Location (git rev-parse --show-toplevel)
if ((git branch --show-current) -ne "my-work") { Fail "Switch to your work branch first: git switch my-work" }
git fetch course --tags --force --quiet
git rev-parse -q --verify "refs/tags/checkpoint-day-$pd" *> $null
if ($LASTEXITCODE -ne 0) { Fail "That checkpoint is not published yet." }

Write-Host "This resets your code to the start of Day $Day (checkpoint-day-$pd)."
Write-Host "Your current work is saved first on a backup branch."
$answer = Read-Host "Type yes to continue"
if ($answer -ne "yes") { Write-Host "Cancelled. Nothing was changed."; exit 0 }

$backup = "backup-" + (Get-Date -Format "yyyyMMdd-HHmmss")
git add -A
git commit -q -m "Save work before catching up"
git branch $backup
git checkout -q -B my-work "checkpoint-day-$pd"
Write-Host "Done. Your old work is on branch '$backup'."
Write-Host "Next: .\scripts\student-start-day.ps1 $Day"
'@

$check = @'
# Student: the Module 00 capstone. Checks Docker, Git and your project, and prints OK or FAIL for each line.
# Safe to run any time, for example when something stops working.
# Usage: .\scripts\student-check.ps1
$script:Fails = 0
function Ok($m)   { Write-Host "[ OK ] $m" -ForegroundColor Green }
function Bad($m)  { Write-Host "[FAIL] $m" -ForegroundColor Red; $script:Fails++ }
function Note($m) { Write-Host "[ -- ] $m" }

Write-Host "Workbase Docker course: setup check"
Write-Host ""

Ok "Windows PowerShell $($PSVersionTable.PSVersion)"
if ($PWD.Path -match "OneDrive") { Bad "This folder is inside OneDrive. Move the project to $HOME\projects" } else { Ok "Not inside OneDrive" }

if (Get-Command git -ErrorAction SilentlyContinue) {
    Ok (git --version)
    $n = git config --global user.name
    $e = git config --global user.email
    if ($n -and $e) { Ok "Git knows your name and email" } else { Bad 'Git does not know who you are. Run: git config --global user.name "Your Name" and git config --global user.email "you@example.com"' }
} else {
    Bad "git is not installed. Run: winget install --id Git.Git -e   (then open a new PowerShell window)"
}

$engineUp = $false
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Bad "The docker command is missing (Module 00, Lecture 4). Open a new PowerShell window if you just installed Docker Desktop."
} else {
    $cv = docker version --format "{{.Client.Version}}" 2>$null
    Ok "Docker client $cv"
    $info = docker info 2>&1 | Out-String
    if ($LASTEXITCODE -eq 0) {
        $engineUp = $true
        $sv = docker version --format "{{.Server.Version}}" 2>$null
        Ok "Docker engine reachable (server $sv)"
        if ($info -notmatch "Docker Desktop") { Note "This does not look like Docker Desktop. Setup B expects Docker Desktop (see Lecture 2)" }
    } else {
        Bad "Cannot reach the Docker engine. Start Docker Desktop and wait until it says 'Engine running'."
    }
    $cmp = docker compose version --short 2>$null
    if ($LASTEXITCODE -eq 0) { Ok "Docker Compose $cmp" } else { Bad "Docker Compose is missing. Update Docker Desktop." }
    if ($engineUp) {
        $hello = docker run --rm hello-world 2>&1 | Out-String
        if ($hello -match "Hello from Docker!") { Ok "A container ran (hello-world)" } else { Bad "hello-world did not run. Output: $hello" }
    }
}

$root = git rev-parse --show-toplevel 2>$null
if ($LASTEXITCODE -ne 0 -or -not $root) {
    Note "Not inside the project folder, so the project checks were skipped (cd $HOME\projects\workbase-api)"
} else {
    Set-Location $root
    $branch = git branch --show-current
    if ($branch -eq "my-work") { Ok "On your work branch (my-work)" } else { Bad "You are on '$branch'. Run: git switch my-work" }
    foreach ($f in @("app/main.py", "alembic.ini", ".dockerignore", ".gitattributes", "requirements.txt")) {
        if (Test-Path $f) { Ok "Found $f" } else { Bad "Missing $f (the project is not at the expected starting point)" }
    }
    if (Select-String -Path "requirements.txt" -Pattern "psycopg2" -Quiet) { Ok "requirements.txt has the PostgreSQL driver" } else { Bad "requirements.txt has no PostgreSQL driver (psycopg2-binary)" }
}

Write-Host ""
if ($script:Fails -eq 0) {
    Write-Host "All checks passed."
} else {
    Write-Host "$($script:Fails) check(s) failed. Fix the [FAIL] lines above, then run this again."
    exit 1
}
'@

Set-Content -Path "scripts\student-start-day.ps1"  -Value $startDay  -Encoding Ascii
Set-Content -Path "scripts\student-finish-day.ps1" -Value $finishDay -Encoding Ascii
Set-Content -Path "scripts\student-catch-up.ps1"   -Value $catchUp   -Encoding Ascii
Set-Content -Path "scripts\student-check.ps1"      -Value $check     -Encoding Ascii

Say "Ready"
Write-Host "Folder:  $WorkDir\$Folder"
Write-Host "Branch:  my-work (all your work goes here)"
Write-Host ""
Write-Host "Next:    cd $WorkDir\$Folder"
Write-Host "         Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned   (once, if scripts are blocked)"
Write-Host "         .\scripts\student-check.ps1        (the Module 00 capstone)"
Write-Host "         .\scripts\student-start-day.ps1 1"
