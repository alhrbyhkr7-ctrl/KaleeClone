param(
    [Parameter(Mandatory = $false)]
    [string]$RepoUrl
)

$ErrorActionPreference = "Stop"

Write-Host "=== KaleeClone GitHub Actions iOS Build Helper ===" -ForegroundColor Green

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "Error: Git is not installed or not in PATH. Install Git from https://git-scm.com/download/win" -ForegroundColor Red
    exit 1
}

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $ScriptDir

if (-not (Test-Path ".git")) {
    Write-Host "Initializing Git repository..." -ForegroundColor Cyan
    git init
}

git branch -M main

git add .
$status = git status --porcelain
if ($status) {
    git commit -m "feat: initial KaleeClone Flutter iOS project and IPA workflow"
} else {
    Write-Host "Working tree already clean." -ForegroundColor Yellow
}

$existingRemote = git remote get-url origin 2>$null
if (-not $existingRemote) {
    if (-not $RepoUrl) {
        $RepoUrl = Read-Host "Enter your GitHub repository URL (e.g. https://github.com/username/kalee-clone.git)"
    }
    if (-not $RepoUrl) {
        Write-Host "Repository URL is required." -ForegroundColor Red
        exit 1
    }
    git remote add origin $RepoUrl
} elseif ($RepoUrl) {
    git remote set-url origin $RepoUrl
}

Write-Host "Pushing to origin/main..." -ForegroundColor Cyan
git push -u origin main

$finalUrl = (git remote get-url origin) -replace '\.git$', ''
Write-Host ""
Write-Host "Push complete! Open GitHub Actions to monitor the build and download KaleeClone-unsigned.ipa:" -ForegroundColor Green
Write-Host "$finalUrl/actions" -ForegroundColor Cyan
