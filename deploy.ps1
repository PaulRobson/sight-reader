#!/usr/bin/env pwsh
[CmdletBinding()]
param(
    [string]$BlogPath = (Join-Path $PSScriptRoot '..\blog'),
    [string]$Message,
    [switch]$NoPush
)
$ErrorActionPreference = 'Stop'

$repo = $PSScriptRoot
$blog = (Resolve-Path $BlogPath).Path
$target = Join-Path $blog 'src\sight-reader'

if (-not (Test-Path (Join-Path $blog '.git'))) { throw "No git repo at $blog" }

$branch = (git -C $blog rev-parse --abbrev-ref HEAD).Trim()
if ($branch -ne 'main') { throw "Blog is on '$branch', expected 'main'" }
if (git -C $blog status --porcelain) { throw 'Blog working copy is not clean; commit or stash changes first' }

Write-Host 'Building...' -ForegroundColor Cyan
npm run build
if ($LASTEXITCODE -ne 0) { throw 'Build failed' }

$sha = (git -C $repo rev-parse --short HEAD).Trim()
if (-not $Message) { $Message = "Deploy sight-reader @ $sha" }

Write-Host "Copying dist -> $target" -ForegroundColor Cyan
if (Test-Path $target) { Remove-Item -Recurse -Force $target }
New-Item -ItemType Directory -Force -Path $target | Out-Null
Copy-Item -Recurse -Force (Join-Path $repo 'dist\*') $target

git -C $blog add src/sight-reader
git -C $blog diff --cached --quiet
if ($LASTEXITCODE -eq 0) { Write-Host 'No changes to deploy.' -ForegroundColor Yellow; exit 0 }

git -C $blog commit -m $Message
if ($NoPush) { Write-Host "Committed (not pushed). Review then: git -C `"$blog`" push" -ForegroundColor Yellow; exit 0 }

git -C $blog push
Write-Host 'Deployed.' -ForegroundColor Green
