# Takes the phone screenshots for Google Play.
# Connect the phone with USB debugging on, open LoteDoc in English and run, in the LoteDoc/B4A folder:
#   powershell -ExecutionPolicy Bypass -File capture-store.ps1
# If adb is not found, add its path:  -Adb "C:\Android\platform-tools\adb.exe"
param([string]$Adb = "")

$ErrorActionPreference = "Stop"
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$out = Join-Path $root "Assets\Icons\play-store\phone-raw"
$sample = Join-Path $root "Modelos\participantes_exemplo.xlsx"

if ($Adb -eq "") {
    $found = Get-Command adb -ErrorAction SilentlyContinue
    if ($found) { $Adb = $found.Source }
}
if ($Adb -eq "") {
    $places = @("C:\Android\platform-tools\adb.exe", "C:\Android\SDK\platform-tools\adb.exe", "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe", "$env:ANDROID_HOME\platform-tools\adb.exe")
    foreach ($place in $places) { if (($Adb -eq "") -and (Test-Path $place)) { $Adb = $place } }
}
if (($Adb -eq "") -or -not (Test-Path $Adb)) { Write-Host "adb.exe was not found. Run again with -Adb and its path; scrcpy also has one in its folder." -ForegroundColor Red; exit 1 }

$state = & $Adb get-state
if ("$state".Trim() -ne "device") { Write-Host "Connect one phone and accept the USB debugging request on it." -ForegroundColor Red; exit 1 }

New-Item -ItemType Directory -Force $out | Out-Null
& $Adb push $sample /sdcard/Download/participantes_exemplo.xlsx | Out-Null
Write-Host "The sample list is in Downloads on the phone. Use it, so that no real names appear." -ForegroundColor Yellow

$screens = @(
    @("1-home", "Home"),
    @("2-files", "Current batch, step 1: a certificate and the sample list chosen"),
    @("3-people", "Current batch, step 2: the participants"),
    @("4-output", "Current batch, step 3: the output"),
    @("5-documents", "Current batch, step 4: the documents, after generating"),
    @("6-pdf", "One finished certificate, open"),
    @("7-templates", "Templates"),
    @("8-dark", "Home in the dark theme")
)
Write-Host "Before you start, in the app: make a new batch with this list, and write a real institution, name and position in Fields." -ForegroundColor Yellow
foreach ($screen in $screens) {
    $answer = Read-Host "Show on the phone: $($screen[1]). Press Enter to take it, or S to skip"
    if ($answer -eq "s") { continue }
    & $Adb shell screencap -p /sdcard/lotedoc-shot.png
    & $Adb pull /sdcard/lotedoc-shot.png (Join-Path $out "$($screen[0]).png") | Out-Null
    Write-Host "  saved $($screen[0]).png" -ForegroundColor Green
}
& $Adb shell rm -f /sdcard/lotedoc-shot.png
Write-Host "Done: $out"
