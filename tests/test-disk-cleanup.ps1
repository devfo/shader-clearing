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

Write-Host 'With preset 99'
$item = "$Presets\D3D Shader Cache"
New-ItemProperty $item -Name StateFlags0099 -Value 2 -PropertyType DWord -Force | Out-Null
$cached = "$env:LOCALAPPDATA\D3DSCache\e8010882af4f153f\F4EB2D6C-ED2B-4BDD-AD9D-F913287E6768.val"
New-Files $cached
$r = Invoke-Bat $Bat '' 'xx'
Write-Host "Fake DirectX cache file was removed: $(-not (Test-Path $cached))"
Check 'exit code 0' ($r.Code -eq 0)
Check 'lists only the ticked item' ($r.Text -match "will clear these items:\r\n  - D3D Shader Cache\r\n\r\n")
Check 'says that Disk Cleanup has finished' ($r.Text -match 'Disk Cleanup has finished')
Check 'Disk Cleanup is no longer running' (-not (Get-Process cleanmgr -ErrorAction Ignore))
$r = Invoke-Bat $Bat '/quiet'
Check 'quiet run returns 0 without prompts' ($r.Code -eq 0 -and $r.Text -notmatch 'Press')

Write-Host 'Unknown argument'
$r = Invoke-Bat $Bat '/silent'
Check 'exit code 5' ($r.Code -eq 5)

Complete-Tests
