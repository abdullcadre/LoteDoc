# Makes LoteDoc-<version>-store.msix, the package for the Microsoft Store. Microsoft signs it, so no certificate is needed.
# First build the package in B4J (Project > Build Standalone Package). Then, in PowerShell, in this folder:
#   powershell -ExecutionPolicy Bypass -File store-msix.ps1          makes the package
#   powershell -ExecutionPolicy Bypass -File store-msix.ps1 -Test    also installs it on this computer (needs the Developer Mode of Windows)
#   powershell -ExecutionPolicy Bypass -File store-msix.ps1 -Remove  removes the test, and what was saved in it
param([switch]$Test, [switch]$Remove)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# Name and publisher of store\AppxManifest.xml, as Windows writes them in the name of the folder of the app
$family = 'AbdulCadre.LoteDoc_d8fhwjnbyg6yj'
try {
    if ($Remove) {
        Get-AppxPackage 'AbdulCadre.LoteDoc' | Remove-AppxPackage
        Write-Output 'Removed.'
        exit 0
    }
    $build = Join-Path $PSScriptRoot 'Objects\temp\build'
    if (-not (Test-Path (Join-Path $build 'bin\LoteDoc.exe'))) { throw 'build the package in B4J first' }
    $theme = Get-Content -Raw (Join-Path $PSScriptRoot '..\Theme.bas')
    if ($theme -notmatch 'APP_VERSION As String = "(\d+\.\d+\.\d+)"') { throw 'APP_VERSION not found in Theme.bas' }
    $version = $Matches[1]
    # brand-exe.ps1 writes the version in the program: a build of another version must not go in this package
    $built = (Get-Item (Join-Path $build 'bin\LoteDoc.exe')).VersionInfo.ProductVersion
    if ($built -ne $version) { throw "the build is version $built and the code is $version. Build the package in B4J again" }

    # Packaging tools of Microsoft, from the official NuGet package. Downloaded once.
    $tools = Join-Path $PSScriptRoot 'Objects\msix-tools'
    $kit = Join-Path $tools 'bin\10.0.26100.0\x64'
    if (-not (Test-Path (Join-Path $kit 'makeappx.exe'))) {
        Write-Output 'Downloading the packaging tools of Microsoft (22 MB)...'
        [void](New-Item -ItemType Directory -Force $tools)
        $zip = Join-Path $tools 'tools.zip'
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing 'https://api.nuget.org/v3-flatcontainer/microsoft.windows.sdk.buildtools/10.0.26100.1742/microsoft.windows.sdk.buildtools.10.0.26100.1742.nupkg' -OutFile $zip
        if ((Get-FileHash $zip -Algorithm SHA256).Hash -ne 'DB432106A12E44FC1055F520B147DF183C86963AB79BAF81D8A4A9DD867E6606') { Remove-Item $zip; throw 'the download is not the expected file. Try again' }
        Expand-Archive $zip $tools -Force
        Remove-Item $zip
    }

    # Everything in build except bin\Data, which holds the batches and templates of this computer
    $root = Join-Path $PSScriptRoot 'Objects\store'
    if ($Test) { Get-AppxPackage 'AbdulCadre.LoteDoc' | Where-Object IsDevelopmentMode | Remove-AppxPackage -PreserveApplicationData }
    if (Test-Path $root) { Remove-Item $root -Recurse -Force }
    $app = Join-Path $root 'app'
    [void](New-Item -ItemType Directory -Force $app)
    & robocopy $build $app /E /XD (Join-Path $build 'bin\Data') /XF run_debug.bat /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw 'the files could not be copied' }
    # The icons of normal size have the plain names of the manifest: the Store looks for these files
    $icons = Join-Path $root 'icons'
    [void](New-Item -ItemType Directory -Force $icons)
    Copy-Item (Join-Path $PSScriptRoot 'store\Assets') $icons -Recurse
    Get-ChildItem (Join-Path $icons 'Assets') -Filter '*.scale-100.png' | Rename-Item -NewName { $_.Name.Replace('.scale-100', '') }
    Copy-Item (Join-Path $icons 'Assets') $app -Recurse
    # Tells LoteDoc that it is the version of the Store (see Database.bas)
    [IO.File]::WriteAllText((Join-Path $app 'bin\store.txt'), $family)
    $manifest = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'store\AppxManifest.xml')).Replace('Version="0.0.0.0"', "Version=`"$version.0`"")
    [IO.File]::WriteAllText((Join-Path $app 'AppxManifest.xml'), $manifest)

    # The Store signs every program of the package, and refuses it (0x800700C1) if one has remains of an old signature.
    # A good signature is the last thing in the file; any other is taken away
    foreach ($file in Get-ChildItem $app -Recurse -File -Include *.exe, *.dll) {
        $bytes = [IO.File]::ReadAllBytes($file.FullName)
        if ($bytes.Length -lt 512 -or $bytes[0] -ne 0x4D -or $bytes[1] -ne 0x5A) { throw "$($file.Name) is not a program of Windows" }
        $at = [BitConverter]::ToInt32($bytes, 0x3C) + 24
        if ([BitConverter]::ToUInt16($bytes, $at) -eq 0x20B) { $at += 144 } else { $at += 128 }
        $start = [BitConverter]::ToInt32($bytes, $at)
        $size = [BitConverter]::ToInt32($bytes, $at + 4)
        if ($start -eq 0 -and $size -eq 0) { continue }
        if ($size -gt 8 -and $start -gt $at -and $start % 8 -eq 0 -and $start + $size -eq $bytes.Length -and [BitConverter]::ToInt32($bytes, $start) -le $size) { continue }
        [Array]::Clear($bytes, $at, 8)
        $file.IsReadOnly = $false
        [IO.File]::WriteAllBytes($file.FullName, $bytes)
        Write-Output "Remains of an old signature taken from $($file.Name)"
    }

    # Index of the icons in every size. Made from a folder with only Assets, so that the names start with Assets, as in the manifest
    & (Join-Path $kit 'makepri.exe') new /pr $icons /cf (Join-Path $PSScriptRoot 'store\priconfig.xml') /mn (Join-Path $app 'AppxManifest.xml') /of (Join-Path $app 'resources.pri') /o | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'the index of the icons was not made' }

    foreach ($name in [regex]::Matches($manifest, 'Assets\\\w+\.png').Value) {
        if (-not (Test-Path (Join-Path $app $name))) { throw "$name is missing" }
    }

    $release = Join-Path $PSScriptRoot "Objects\$version"
    [void](New-Item -ItemType Directory -Force $release)
    $out = Join-Path $release "LoteDoc-$version-store.msix"
    $log = & (Join-Path $kit 'makeappx.exe') pack /o /h SHA256 /d $app /p $out
    if ($LASTEXITCODE -ne 0) { throw ($log -join "`n") }
    Write-Output "Ready for the Microsoft Store: $out"

    if ($Test) {
        try { Add-AppxPackage -Register (Join-Path $app 'AppxManifest.xml') }
        catch { throw "not installed for the test. Turn on Developer Mode in the Settings of Windows, and close LoteDoc. $_" }
        Write-Output 'Installed for the test: open LoteDoc from the Start menu.'
    }
} catch {
    Write-Output "Package NOT ready: $_"
    exit 1
}
