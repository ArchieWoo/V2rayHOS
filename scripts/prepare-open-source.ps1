param(
  [switch]$Clean,
  [switch]$NoBackup
)

$ErrorActionPreference = "Stop"

$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $Root

$Profile = Join-Path $Root "build-profile.json5"
$Example = Join-Path $Root "build-profile.json5.example"
$Backup = Join-Path $Root "build-profile.local.json5"

if (-not (Test-Path -LiteralPath $Example)) {
  throw "Missing build-profile.json5.example"
}

if (Test-Path -LiteralPath $Profile) {
  if (-not $NoBackup) {
    Copy-Item -Force $Profile $Backup
    Write-Host "[OK] Backed up build-profile.json5 -> build-profile.local.json5"
  }
  Copy-Item -Force $Example $Profile
  Write-Host "[OK] Replaced build-profile.json5 with the sanitized example."
} else {
  Copy-Item -Force $Example $Profile
  Write-Host "[OK] Created build-profile.json5 from the sanitized example."
}

if ($Clean) {
  foreach ($path in @(
    ".hvigor",
    ".idea",
    ".appanalyzer",
    "oh_modules",
    "entry\build",
    "entry\.cxx",
    "build"
  )) {
    $full = Join-Path $Root $path
    if (Test-Path -LiteralPath $full) {
      Remove-Item -Recurse -Force $full
      Write-Host "[OK] Removed $path"
    }
  }
  Get-ChildItem -Path $Root -Filter "Crash_*.dmp" -File -ErrorAction SilentlyContinue | ForEach-Object {
    Remove-Item -Force $_.FullName
    Write-Host "[OK] Removed $($_.Name)"
  }
}

Write-Host ""
Write-Host "Before publishing, review and run the following (they change git index/history):"
Write-Host "  git rm -r --cached .hvigor .idea .appanalyzer oh_modules entry/build entry/.cxx"
Write-Host "  git rm --cached build-profile.json5 local.properties"
Write-Host "  git rm --cached Crash_*.dmp"
Write-Host ""
Write-Host "If these files were already committed, the current git history still contains them."
Write-Host "Use a fresh repository or git filter-repo / BFG to rewrite history, then rotate signing material."
Write-Host "See docs/open-source-release.md for details."
Write-Host ""
Write-Host "Local build signing config is backed up at build-profile.local.json5 (gitignored)."
Write-Host "Restore with: Copy-Item -Force build-profile.local.json5 build-profile.json5"
