# Shared helpers for the script tests. The tests change the registry and start and stop
# processes, so they only run on GitHub's disposable machines.
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true') { throw 'These tests only run on GitHub Actions.' }

$Repo = Split-Path $PSScriptRoot
$script:Failures = 0

function Check($What, $Ok) {
    if ($Ok) { Write-Host "  ok    $What" }
    else { Write-Host "  FAIL  $What"; $script:Failures++ }
}

# Runs a script the way another program would. Returns its output and exit code.
# Each entry of $Keys is typed separately, because "set /p" swallows everything that is waiting.
# A script block in $Keys is run at that point instead.
function Invoke-Bat($Name, $Arguments = '', [object[]]$Keys = @()) {
    $info = [Diagnostics.ProcessStartInfo]::new($env:ComSpec)
    $info.Arguments = "/d /s /c `"`"$Repo\$Name`" $Arguments`""
    $info.UseShellExecute = $false
    $info.RedirectStandardInput = $true
    $info.RedirectStandardOutput = $true
    $process = [Diagnostics.Process]::Start($info)
    $output = $process.StandardOutput.ReadToEndAsync()
    foreach ($key in $Keys) { 
        Start-Sleep -Milliseconds 1500
        if ($key -is [scriptblock]) { & $key } else { $process.StandardInput.Write($key); $process.StandardInput.Flush() }
    }
    $process.StandardInput.Close()
    if (-not $process.WaitForExit(60000)) { $process.Kill($true); throw "$Name did not finish" }
    Write-Host ($output.Result -replace '(?m)^', '    | ')
    [pscustomobject]@{ Code = $process.ExitCode; Text = $output.Result }
}

function New-Files([string[]]$Paths) {
    foreach ($path in $Paths) { New-Item -ItemType File -Force -Path $path | Out-Null }
}

# Runs a block with a SystemRoot that has no System32, so that no Windows tool is found.
function Use-EmptyWindows([scriptblock]$Block) {
    $real = $env:SystemRoot
    $env:SystemRoot = "$env:RUNNER_TEMP\no-windows"
    try { & $Block } finally { $env:SystemRoot = $real }
}

function Test-FileFormat($Name) {
    $bytes = [IO.File]::ReadAllBytes("$Repo\$Name")
    $text = [Text.Encoding]::Latin1.GetString($bytes)
    Check 'Windows line endings only' ($text -notmatch '(?<!\r)\n')
    Check 'plain ASCII only' (-not ($bytes | Where-Object { $_ -gt 127 }))
}

function Complete-Tests {
    if ($script:Failures) { Write-Host "$script:Failures checks failed"; exit 1 }
    Write-Host 'All checks passed'; exit 0
}
