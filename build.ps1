param([string]$Godot="godot")
$ErrorActionPreference="Stop"
Set-Location $PSScriptRoot
New-Item -ItemType Directory -Force build | Out-Null
function Invoke-Verified([string]$EnginePath,[string[]]$Arguments,[string]$Expected) {
    $log = & $EnginePath @Arguments 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0 -or $log -match 'ERROR:' -or $log -notmatch $Expected) {
        throw $log
    }
    Write-Output "Passed $Expected"
}
foreach ($test in @("action","profile","notices")) {
    Invoke-Verified $Godot @("--headless","--quit-after","10","--script","tests/$test.gd") "PASS"
}
$package="build/Moonfall-0.2.0-alpha"
Invoke-Verified $Godot @("--headless","--export-release","Windows","$package.exe") "Godot Engine"
Invoke-Verified "$PSScriptRoot/$package.exe" @("--headless","--quit-after","10","--","--qa-smoke") "PASS runtime"
Invoke-Verified "$PSScriptRoot/$package.exe" @("--quit-after","30","--","--preview") "Captured action"
Compress-Archive -LiteralPath "$package.exe","README.md","docs","build/NOTICES.txt" -DestinationPath "$package.zip" -Force
Get-FileHash "$package.zip"
