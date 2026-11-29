param(
  [switch]$SkipBuild,
  [switch]$SkipInstall,
  [switch]$ShowLogs
)

$ErrorActionPreference = "Stop"

$ProjectRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$DevEco = "C:\Program Files\Huawei\DevEco Studio"
$Node = Join-Path $DevEco "tools\node\node.exe"
$Hvigor = Join-Path $DevEco "tools\hvigor\bin\hvigorw.js"
$Hdc = Join-Path $DevEco "sdk\default\openharmony\toolchains\hdc.exe"
$Sdk = Join-Path $DevEco "sdk"
$Hap = Join-Path $ProjectRoot "entry\build\default\outputs\default\entry-default-signed.hap"

function Assert-Path([string]$Path, [string]$Name) {
  if (-not (Test-Path -LiteralPath $Path)) {
    throw "Missing $Name`: $Path"
  }
}

function Check-Hap([string]$Path) {
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = [System.IO.Compression.ZipFile]::OpenRead($Path)
  try {
    $names = @($zip.Entries | ForEach-Object { $_.FullName })
    foreach ($required in @(
      "libs/arm64-v8a/libxray.so",
      "libs/arm64-v8a/libv2rayhoscore.so",
      "module.json"
    )) {
      if ($names -notcontains $required) {
        throw "HAP missing required entry: $required"
      }
    }
    Write-Host "[OK] HAP contains libxray.so, libv2rayhoscore.so, module.json"
  } finally {
    $zip.Dispose()
  }
}

Assert-Path $Node "node.exe"
Assert-Path $Hvigor "hvigorw.js"
Assert-Path $Hdc "hdc.exe"

if (-not $SkipBuild) {
  $env:DEVECO_SDK_HOME = $Sdk
  Push-Location $ProjectRoot
  try {
    & $Node $Hvigor --mode module -p product=default -p buildMode=debug assembleHap --no-daemon
    if ($LASTEXITCODE -ne 0) {
      throw "hvigor build failed with exit code $LASTEXITCODE"
    }
  } finally {
    Pop-Location
  }
}

Assert-Path $Hap "signed HAP"
Check-Hap $Hap

if (-not $SkipInstall) {
  Write-Host "Checking connected HarmonyOS devices..."
  $targets = & $Hdc list targets 2>&1
  Write-Host ($targets | Out-String)
  if (($targets -join "`n") -match "\[Empty\]" -or ($targets -join "`n").Trim().Length -eq 0) {
    throw "No device connected. Enable Developer mode + USB debugging, then run again."
  }

  & $Hdc install -r $Hap
  if ($LASTEXITCODE -ne 0) {
    throw "hdc install failed with exit code $LASTEXITCODE"
  }

  & $Hdc shell hilog -r | Out-Null
  & $Hdc shell aa start -a EntryAbility -b com.v2ray.hos | Out-Null
  Write-Host "[OK] Installed and launched com.v2ray.hos"
}

if ($ShowLogs) {
  Write-Host "Tailing V2rayHOS logs (Ctrl+C to stop)..."
  & $Hdc shell hilog | Select-String -Pattern "V2rayHOS|VpnEntryAbility|V2rayNative|com.v2ray.hos"
}
