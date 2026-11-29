param(
  [string]$HapPath = "",
  [string]$BundleName = "com.v2ray.hos",
  [string]$AbilityName = "EntryAbility",
  [switch]$SkipLaunch
)

$ErrorActionPreference = "Stop"

$DevEco = "C:\Program Files\Huawei\DevEco Studio"
$Hdc = Join-Path $DevEco "sdk\default\openharmony\toolchains\hdc.exe"

if (-not (Test-Path -LiteralPath $Hdc)) {
  throw "hdc not found: $Hdc"
}

if ([string]::IsNullOrWhiteSpace($HapPath)) {
  $candidates = @(
    (Join-Path (Get-Location) "entry\build\default\outputs\default\entry-default-signed.hap"),
    (Join-Path (Get-Location) "release\entry-default-signed.hap"),
    (Join-Path (Get-Location) "release\V2rayHOS-signed.hap")
  )
  foreach ($candidate in $candidates) {
    if (Test-Path -LiteralPath $candidate) {
      $HapPath = $candidate
      break
    }
  }
}

if (-not (Test-Path -LiteralPath $HapPath)) {
  throw "HAP not found. Pass -HapPath <path-to-signed.hap>."
}

Write-Host "HAP: $HapPath"
Write-Host "Checking connected devices..."
$targets = & $Hdc list targets 2>&1
Write-Host ($targets | Out-String)

$targetText = ($targets -join "`n").Trim()
if ($targetText.Length -eq 0 -or $targetText -match "\[Empty\]") {
  throw "No device connected. Enable Developer mode + USB debugging, then retry."
}

& $Hdc install -r $HapPath
if ($LASTEXITCODE -ne 0) {
  throw "hdc install failed with exit code $LASTEXITCODE. If this is a debug HAP signed by someone else, its profile is bound to their device UDIDs. Rebuild with your own DevEco signing."
}

Write-Host "[OK] Installed $BundleName"

if (-not $SkipLaunch) {
  & $Hdc shell hilog -r | Out-Null
  & $Hdc shell aa start -a $AbilityName -b $BundleName | Out-Null
  Write-Host "[OK] Launched $BundleName/$AbilityName"
}

Write-Host ""
Write-Host "Next: open the app, import a node/subscription, tap Start, and allow the system VPN dialog."
Write-Host "If the HAP was signed with someone else's debug profile, it will not install on your device."
