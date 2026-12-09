# Package the Windows x64 Flutter release as one self-contained EXE.
[CmdletBinding()]
param([switch]$SmokeTest)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$release = (Resolve-Path (Join-Path $root 'build\windows\x64\runner\Release')).Path
$dist = Join-Path $root 'dist'
$setup = Join-Path $dist 'GR8 Installer.exe'
$logo = 'data\flutter_assets\assets\brand-source\logo.png'
$icon = 'data\flutter_assets\assets\brand-source\app-icon.png'
foreach ($file in @('gr8_app.exe', 'flutter_windows.dll', $logo, $icon, 'data\flutter_assets\assets\demo\video\master.m3u8', 'data\flutter_assets\assets\demo\audio\master.m3u8')) {
    if (-not (Test-Path -LiteralPath (Join-Path $release $file) -PathType Leaf)) {
        throw "Missing release file: $file"
    }
}

# Ship the supported Visual C++ app-local runtime so installation does not
# require an administrator or a separate redist download.
$programFilesX86 = [Environment]::GetFolderPath('ProgramFilesX86')
$vswhere = Join-Path $programFilesX86 'Microsoft Visual Studio\Installer\vswhere.exe'
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if ($LASTEXITCODE -ne 0 -or -not $vs) { throw 'Visual Studio C++ toolchain not found' }
$redist = Get-ChildItem (Join-Path $vs 'VC\Redist\MSVC') -Directory |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' -and (Test-Path (Join-Path $_.FullName 'x64\Microsoft.VC143.CRT')) } |
    Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (-not $redist) { throw 'Visual C++ x64 app-local redistributable not found' }
Copy-Item (Join-Path $redist.FullName 'x64\Microsoft.VC143.CRT\*.dll') $release -Force
foreach ($file in @('vcruntime140.dll', 'vcruntime140_1.dll', 'msvcp140.dll')) {
    if (-not (Test-Path (Join-Path $release $file))) { throw "Missing runtime DLL: $file" }
}

# The windows-2022 runner provides Inno Setup 6. Local builds require it.
$compiler = Join-Path $programFilesX86 'Inno Setup 6\ISCC.exe'
if (-not (Test-Path $compiler)) {
    $command = Get-Command ISCC.exe -ErrorAction SilentlyContinue
    if (-not $command) { throw 'Install Inno Setup 6 before packaging' }
    $compiler = $command.Source
}
$versionLine = Select-String -Path (Join-Path $root 'pubspec.yaml') -Pattern '^version:\s*(\d+\.\d+\.\d+)(?:\+\d+)?\s*$'
if (-not $versionLine) { throw 'Expected semantic application version in pubspec.yaml' }
$version = $versionLine.Matches[0].Groups[1].Value
New-Item -ItemType Directory -Path $dist -Force | Out-Null
if (Test-Path $setup) { Remove-Item -LiteralPath $setup -Force }
& $compiler "/DReleaseDir=$release" "/DOutputDir=$dist" "/DAppVersion=$version" (Join-Path $PSScriptRoot 'gr8.iss')
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $setup -PathType Leaf)) {
    throw 'Inno Setup compilation failed'
}
Get-FileHash -Algorithm SHA256 $setup | Format-List

if ($SmokeTest) {
    # Never overwrite an existing user installation when doing a local test.
    $uninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{2F699AF3-5C68-4BB9-9CB9-4FA123FCEBA1}_is1'
    if (Test-Path $uninstallKey) { throw 'Use a clean Windows runner for installer smoke test' }
    $install = Join-Path ([System.IO.Path]::GetTempPath()) ('gr8-install-' + [guid]::NewGuid().ToString('N'))
    $process = $null
    try {
        $result = Start-Process -FilePath $setup -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-', ('/DIR="' + $install + '"')) -Wait -PassThru
        if ($result.ExitCode -ne 0) { throw "Installer exit code: $($result.ExitCode)" }
        foreach ($file in Get-ChildItem -LiteralPath $release -Recurse -File) {
            if ($file.Extension -eq '.pdb') { continue }
            $relative = [System.IO.Path]::GetRelativePath($release, $file.FullName)
            $installedName = if ($relative -eq 'gr8_app.exe') { 'GR8 Academy.exe' } else { $relative }
            $installed = Join-Path $install $installedName
            if (-not (Test-Path $installed -PathType Leaf)) { throw "Missing installed file: $relative" }
            if ((Get-FileHash $file.FullName).Hash -ne (Get-FileHash $installed).Hash) {
                throw "Installed file differs: $relative"
            }
        }
        $linkPath = Join-Path ([Environment]::GetFolderPath('Programs')) 'GR8 Academy Demo.lnk'
        if (-not (Test-Path $linkPath)) { throw 'GR8 Start menu shortcut missing' }
        $shell = New-Object -ComObject WScript.Shell
        $link = $shell.CreateShortcut($linkPath)
        $installedExe = Join-Path $install 'GR8 Academy.exe'
        if ($link.TargetPath -ne $installedExe -or -not $link.IconLocation.StartsWith($installedExe)) {
            throw 'Unexpected GR8 shortcut target or icon'
        }
        if (Test-Path (Join-Path $install 'gr8_app.exe')) { throw 'Legacy executable was included' }
        $process = Start-Process -FilePath $installedExe -WorkingDirectory $install -PassThru
        Start-Sleep -Seconds 5
        $process.Refresh()
        if ($process.HasExited) { throw "Installed GR8 exited early: $($process.ExitCode)" }
        Write-Host 'Installer, full payload, shortcut and application launch verified.'
    } finally {
        if ($null -ne $process -and -not $process.HasExited) {
            Stop-Process -Id $process.Id -Force
            $process.WaitForExit()
        }
        $uninstaller = Join-Path $install 'unins000.exe'
        if (Test-Path $uninstaller) {
            $result = Start-Process -FilePath $uninstaller -ArgumentList @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART') -Wait -PassThru
            if ($result.ExitCode -ne 0) { throw "Uninstaller exit code: $($result.ExitCode)" }
        }
    }
    if (Test-Path (Join-Path $install 'GR8 Academy.exe')) { throw 'Uninstall left the executable installed' }
    if (Test-Path $linkPath) { throw 'Uninstall left the Start menu shortcut' }
    if (Test-Path $uninstallKey) { throw 'Uninstall registration remains' }
    Write-Host 'Uninstall verified.'
}
Write-Host "Installer ready: $setup"
