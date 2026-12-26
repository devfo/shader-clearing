. "$PSScriptRoot\common.ps1"

$Root = Join-Path $env:RUNNER_TEMP "gpu $([char]0xDC)! & Co"
$Local = "$Root\Local"
$RealLocal = $env:LOCALAPPDATA

$Scripts = @{
    'Clean Nvidia and Win Shaders.bat' = @{
        Vendor = 'NVIDIA'
        Caches = "$Local\NVIDIA\DXCache", "$Root\LocalLow\NVIDIA\PerDriverVersion\DXCache", "$Local\NVIDIA\GLCache", "$Local\NVIDIA Corporation\NV_Cache", "$Local\D3DSCache"
        Keep   = "$Local\NVIDIA\OtherFolder\settings.dat", "$Local\NVIDIA\file.txt", "$Root\LocalLow\NVIDIA\other.txt", "$Root\LocalLow\NVIDIA\PerDriverVersion\other.txt", "$Local\NVIDIA Corporation\other.txt", "$Local\AMD\DxCache\a.bin", "$Local\Other\a.txt"
    }
    'Clean AMD and Win Shaders.bat' = @{
        Vendor = 'AMD'
        Caches = "$Local\AMD\DxCache", "$Root\LocalLow\AMD\DxCache", "$Local\AMD\DxcCache", "$Local\AMD\DX9Cache", "$Local\AMD\VkCache", "$Local\AMD\GLCache", "$Local\AMD\OglCache", "$Local\D3DSCache"
        Keep   = "$Local\AMD\CN\settings.dat", "$Local\AMD\file.txt", "$Root\LocalLow\AMD\other.txt", "$Local\NVIDIA\DXCache\a.bin", "$Local\Other\a.txt"
    }
}

function Reset-Folders($Info) {
    if (Test-Path -LiteralPath $Root) { Remove-Item -LiteralPath $Root -Recurse -Force }
    New-Files ($Info.Keep + ($Info.Caches | ForEach-Object { "$_\a.bin"; "$_\sub folder\b.bin" }))
}
function Count-Files($Paths) { @(Get-ChildItem -LiteralPath $Paths -Recurse -File -Force -ErrorAction Ignore).Count }

foreach ($Bat in $Scripts.Keys) {
    $info = $Scripts[$Bat]
    $total = $info.Caches.Count
    Write-Host "--- $Bat"
    $env:LOCALAPPDATA = $Local

    Write-Host 'File format'
    Test-FileFormat $Bat

    Write-Host 'Quiet run clears the named caches, and nothing else'
    Reset-Folders $info
    Set-ItemProperty -LiteralPath "$($info.Caches[0])\a.bin" IsReadOnly $true
    (Get-Item -LiteralPath "$($info.Caches[1])\sub folder").Attributes = 'Directory, Hidden, System'
    $r = Invoke-Bat $Bat '/quiet'
    Check 'exit code 0' ($r.Code -eq 0)
    Check 'all caches are empty' ((Count-Files $info.Caches) -eq 0)
    Check 'other files are kept' (@($info.Keep | Where-Object { Test-Path -LiteralPath $_ }).Count -eq $info.Keep.Count)
    Check "reports $total cleared" ($r.Text -match "Done: $total cleared, 0 not found, 0 in use, 0 failed")
    Check 'no prompts' ($r.Text -notmatch 'Press')

    Write-Host 'No card of this brand: still clears the Windows cache'
    Reset-Folders $info
    $info.Caches | Select-Object -SkipLast 1 | ForEach-Object { Remove-Item -LiteralPath $_ -Recurse }
    $r = Invoke-Bat $Bat '/quiet'
    Check 'exit code 0' ($r.Code -eq 0)
    Check 'says no cache of this brand was found' ($r.Text -match "No $($info.Vendor) shader cache was found")
    Check 'Windows cache is cleared' ($r.Text -match 'Done: 1 cleared' -and (Count-Files $info.Caches[-1]) -eq 0)

    Write-Host 'Locked file is reported as in use'
    Reset-Folders $info
    $lock = [IO.File]::Open("$($info.Caches[0])\sub folder\b.bin", 'Open', 'Read', 'None')
    $r = Invoke-Bat $Bat '/quiet'
    $lock.Dispose()
    Check 'exit code 1' ($r.Code -eq 1)
    Check 'reports 1 of 2 left' ($r.Text -match "In use\s+$($info.Vendor) DirectX cache, 1 of 2")
    Check 'the rest is cleared' ((Count-Files $info.Caches) -eq 1)

    Write-Host 'Missing permission is reported as failed'
    Reset-Folders $info
    icacls $info.Caches[0] /deny '*S-1-1-0:(OI)(CI)(WD,AD,DE,DC)' | Out-Null
    $r = Invoke-Bat $Bat '/quiet'
    icacls $info.Caches[0] /remove:d '*S-1-1-0' | Out-Null
    Check 'exit code 1' ($r.Code -eq 1)
    Check 'reported as failed' ($r.Text -match "Failed\s+$($info.Vendor) DirectX cache, \d of 2")
    Check 'the protected file is still there' (Test-Path -LiteralPath "$($info.Caches[0])\a.bin")
    Check 'the other caches are cleared' ((Count-Files ($info.Caches | Select-Object -Skip 1)) -eq 0)

    Write-Host 'Normal run asks first'
    Reset-Folders $info
    $r = Invoke-Bat $Bat '' 'xx'
    Check 'exit code 0' ($r.Code -eq 0)
    Check 'lists the caches before the prompt' ($r.Text -match '(?s)This will clear.*D3DSCache.*Press any key to start.*Cleared')
    Check 'all caches are empty' ((Count-Files $info.Caches) -eq 0)

    Write-Host 'Does nothing without a user folder or with an unknown argument'
    Reset-Folders $info
    $before = Count-Files $Root
    $r = Invoke-Bat $Bat '/silent'
    Check 'unknown argument returns 5' ($r.Code -eq 5)
    $env:LOCALAPPDATA = $null
    $r = Invoke-Bat $Bat '/quiet'
    Check 'missing LOCALAPPDATA returns 5' ($r.Code -eq 5)
    Check 'nothing deleted' ((Count-Files $Root) -eq $before)
}
$env:LOCALAPPDATA = $RealLocal

Complete-Tests
