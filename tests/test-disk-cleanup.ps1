. "$PSScriptRoot\common.ps1"
$Bat = 'Clean DirectX Shader with Disk-Cleanup.bat'
$Presets = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches'

Write-Host 'File format'
Test-FileFormat $Bat

Write-Host "Disk Cleanup present: $(Test-Path "$env:SystemRoot\System32\cleanmgr.exe")"
Write-Host "Items: $((Get-ChildItem $Presets).PSChildName -join ', ')"

Write-Host 'Without preset 99'
Get-ChildItem $Presets | Remove-ItemProperty -Name StateFlags0099 -ErrorAction Ignore
$r = Invoke-Bat $Bat '/quiet'
Check 'exit code 4' ($r.Code -eq 4)
Check 'explains the setup' ($r.Text -match 'without /quiet')

Write-Host 'A preset with nothing ticked counts as missing'
Get-ChildItem $Presets | New-ItemProperty -Name StateFlags0099 -Value 0 -PropertyType DWord -Force | Out-Null
$r = Invoke-Bat $Bat '/quiet'
Check 'exit code 4' ($r.Code -eq 4)

function Set-Preset([string[]]$Ticked) {
    foreach ($name in (Get-ChildItem $Presets).PSChildName) {
        New-ItemProperty "$Presets\$name" -Name StateFlags0099 -Value ($name -in $Ticked ? 2 : 0) -PropertyType DWord -Force | Out-Null
    }
}
# "Temporary Files" removes old files from TEMP, which shows whether Disk Cleanup really ran.
$old = "$env:TEMP\cleanup-marker.tmp"
function Reset-Marker { New-Files $old; $f = Get-Item $old; $f.CreationTime = $f.LastWriteTime = $f.LastAccessTime = (Get-Date).AddDays(-60) }

Write-Host 'Quiet run refuses a preset with other items'
Set-Preset 'D3D Shader Cache', 'Temporary Files'
Reset-Marker
$r = Invoke-Bat $Bat '/quiet'
Check 'exit code 4' ($r.Code -eq 4)
Check 'names the other item' ($r.Text -match '- Temporary Files')
Check 'nothing was run' ((Test-Path $old) -and $r.Text -notmatch 'has finished')

Write-Host 'Normal run warns about other items and then runs them all'
$r = Invoke-Bat $Bat '' 'xx'
Check 'exit code 0' ($r.Code -eq 0)
Check 'warns before the prompt' ($r.Text -match '(?s)- Temporary Files.*WARNING.*Press any key to start')
Check 'Disk Cleanup really deleted something' (-not (Test-Path $old))

Write-Host 'A preset without the shader cache is refused'
Set-Preset 'Temporary Files'
Reset-Marker
$r = Invoke-Bat $Bat '/quiet'
Check 'quiet: exit code 4' ($r.Code -eq 4)
$r = Use-EmptyWindows { Invoke-Bat $Bat '/quiet' }
Check 'no Disk Cleanup on the PC: exit code 5' ($r.Code -eq 5 -and $r.Text -match 'not available')
Check 'nothing was run' (Test-Path $old)

Write-Host 'With preset 99'
Set-Preset 'D3D Shader Cache'
$r = Invoke-Bat $Bat '' 'xx'
Check 'exit code 0' ($r.Code -eq 0)
Check 'lists only the ticked item' ($r.Text -match "will clear these items:\r\n  - D3D Shader Cache\r\n\r\n")
Check 'no warning' ($r.Text -notmatch 'WARNING')
Check 'says that Disk Cleanup has finished' ($r.Text -match 'Disk Cleanup has finished')
Check 'Disk Cleanup is no longer running' (-not (Get-Process cleanmgr -ErrorAction Ignore))
$r = Invoke-Bat $Bat '/quiet'
Check 'quiet run returns 0 without prompts' ($r.Code -eq 0 -and $r.Text -notmatch 'Press')

Write-Host 'Unknown argument'
$r = Invoke-Bat $Bat '/silent'
Check 'exit code 5' ($r.Code -eq 5)

Complete-Tests
