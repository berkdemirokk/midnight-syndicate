param([Parameter(Mandatory)][string] $Godot)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$vs = & "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'Visual C++ x64 tools required' }
& "$vs\Common7\Tools\Launch-VsDevShell.ps1" -Arch amd64 -HostArch amd64 -SkipAutomaticLocation
$work = New-Item -ItemType Directory -Force "$root\build\timer"
Push-Location $work
try {
    & $Godot --headless --dump-gdextension-interface
    if ($LASTEXITCODE) { throw 'Godot interface dump failed' }
    & cl.exe /nologo /std:c++17 /O2 /MT /LD /I. "$PSScriptRoot\frame_timer.cpp" /link /OUT:frame_timer.dll
    if ($LASTEXITCODE) { throw 'Windows timer build failed' }
    $dest = New-Item -ItemType Directory -Force "$root\game\windows_timer"
    Copy-Item frame_timer.dll,"$PSScriptRoot\frame_timer.gdextension" -Destination $dest -Force
} finally {
    Pop-Location
}
