. "$PSScriptRoot\common.ps1"
$Bat = 'Clean CS2 Shaders.bat'

# A library path with an umlaut, spaces, an exclamation mark and an ampersand.
$Root = Join-Path $env:RUNNER_TEMP 'cs2'
$Steam = "$Root\Steam App"
$Library = "$Root\Spiele $([char]0xDC)! & Co"
$Game = "$Library\steamapps\common\Counter-Strike Global Offensive"
$Manifest = "$Library\steamapps\appmanifest_730.acf"
$Cache = "$Library\steamapps\shadercache\730"
$OldCache = "$Steam\steamapps\shadercache\730"
$Shaders = 'csgo\shaders_pc_dir.vpk', 'csgo\shaders_pc_000.vpk', 'core\shaders_pc_dir.vpk' | ForEach-Object { "$Game\game\$_" }
$Keep = "$Game\game\csgo\pak01_dir.vpk", "$Game\game\csgo\my_shaders_x", "$Game\game\csgo\shaders_folder\file", "$Library\steamapps\shadercache\440\file"

function Reset-Game {
    if (Test-Path $Root) { Get-ChildItem $Root -Recurse -File | ForEach-Object { $_.IsReadOnly = $false }; Remove-Item $Root -Recurse -Force }
    New-Files ($Shaders + $Keep + $Manifest + "$Cache\fozpipelinesv6\a.foz" + "$Cache\b.bin" + "$OldCache\c.bin")
    New-Item -ItemType Directory -Force "$Steam\config" | Out-Null
    $escaped = $Library.Replace('\', '\\')
    $vdf = "`"libraryfolders`"`n{`n`t`"0`"`n`t{`n`t`t`"path`"`t`t`"$($Steam.Replace('\','\\'))`"`n`t}`n`t`"1`"`n`t{`n`t`t`"path`"`t`t`"$escaped`"`n`t`t`"label`"`t`t`"`"`n`t`t`"apps`"`n`t`t{`n`t`t`t`"730`"`t`t`"1`"`n`t`t}`n`t}`n}`n"
    [IO.File]::WriteAllText("$Steam\config\libraryfolders.vdf", $vdf)
}
function Count-Left($Paths) { @($Paths | Where-Object { Test-Path -LiteralPath $_ }).Count }
function Count-Cache { @(Get-ChildItem -LiteralPath $Cache, $OldCache -Recurse -File).Count }

New-Item -Force 'HKCU:\Software\Valve\Steam' | Out-Null
Set-ItemProperty 'HKCU:\Software\Valve\Steam' SteamPath $Steam.Replace('\', '/').ToLower()

Write-Host 'File format'
Test-FileFormat $Bat

Write-Host 'Quiet run clears everything it names, and nothing else'
Reset-Game
Set-ItemProperty -LiteralPath $Shaders[1] IsReadOnly $true
(Get-Item -LiteralPath $Shaders[2]).Attributes = 'Hidden'
(Get-Item -LiteralPath "$Cache\fozpipelinesv6").Attributes = 'Directory, Hidden, System'
$r = Invoke-Bat $Bat '/quiet'
Check 'exit code 0' ($r.Code -eq 0)
Check 'shader files are gone' ((Count-Left $Shaders) -eq 0)
Check 'both Steam caches are empty' ((Count-Cache) -eq 0)
Check 'cache folder itself is kept' (Test-Path -LiteralPath $Cache)
Check 'other files are kept' ((Count-Left $Keep) -eq $Keep.Count)
Check 'reports 4 cleared' ($r.Text -match 'Done: 4 cleared, 0 not found, 0 in use, 0 failed')
Check 'prints the next step' ($r.Text -match 'Verify integrity')
Check 'no prompts' ($r.Text -notmatch 'Press')

Write-Host 'Second run finds nothing'
$r = Invoke-Bat $Bat '/QUIET'
Check 'exit code 0' ($r.Code -eq 0)
Check 'reports not found' ($r.Text -match 'Done: 0 cleared, 4 not found')
Check 'still prints the next step' ($r.Text -match 'Verify integrity')

Write-Host 'Refuses while CS2 is running'
Reset-Game
Copy-Item "$env:SystemRoot\System32\PING.EXE" "$Root\cs2.exe"
$cs2 = Start-Process "$Root\cs2.exe" '-n 100 127.0.0.1' -PassThru -WindowStyle Hidden
Start-Sleep 1
$r = Invoke-Bat $Bat '/quiet'
Check 'exit code 2' ($r.Code -eq 2)
$i = Invoke-Bat $Bat '' 'x'
Check 'exit code 2 with prompts' ($i.Code -eq 2 -and $i.Text -match 'close CS2 and run this script again')
Check 'nothing deleted' ((Count-Left $Shaders) -eq 3 -and (Count-Cache) -eq 3)
Stop-Process -Id $cs2.Id; $cs2.WaitForExit()

Write-Host 'Refuses when CS2 is started while the prompt is open'
Reset-Game
Copy-Item "$env:SystemRoot\System32\PING.EXE" "$Root\cs2.exe"
$start = { $script:cs2 = Start-Process "$Root\cs2.exe" '-n 100 127.0.0.1' -PassThru -WindowStyle Hidden; Start-Sleep 1 }
$r = Invoke-Bat $Bat '' $start, 'x', 'x'
Check 'the prompt was shown first' ($r.Text -match 'Press any key to start')
Check 'exit code 2' ($r.Code -eq 2)
Check 'nothing deleted' ((Count-Left $Shaders) -eq 3 -and (Count-Cache) -eq 3)
Stop-Process -Id $cs2.Id; $cs2.WaitForExit()

Write-Host 'Refuses when Windows cannot list the running programs'
$r = Use-EmptyWindows { Invoke-Bat $Bat '/quiet' }
Check 'exit code 5' ($r.Code -eq 5 -and $r.Text -match 'could not tell whether CS2 is running')
Check 'nothing deleted' ((Count-Left $Shaders) -eq 3 -and (Count-Cache) -eq 3)

Write-Host 'Locked files are reported as in use'
Reset-Game
$locks = $Shaders[0], "$Cache\fozpipelinesv6\a.foz" | ForEach-Object { [IO.File]::Open($_, 'Open', 'Read', 'None') }
$r = Invoke-Bat $Bat '/quiet'
$locks | ForEach-Object { $_.Dispose() }
Check 'exit code 1' ($r.Code -eq 1)
Check 'csgo folder in use, 1 of 2 left' ($r.Text -match 'In use\s+CS2 shader files \(csgo\), 1 of 2')
Check 'cache in use, 1 of 2 left' ($r.Text -match 'In use\s+Steam shader cache for CS2, 1 of 2')
Check 'the rest is cleared' ((Count-Left $Shaders) -eq 1)

Write-Host 'Missing permission is reported as failed'
Reset-Game
$csgo = "$Game\game\csgo"
icacls $csgo /deny "*S-1-1-0:(OI)(CI)(WD,AD,DE,DC)" | Out-Null
$r = Invoke-Bat $Bat '/quiet'
icacls $csgo /remove:d "*S-1-1-0" | Out-Null
Check 'exit code 1' ($r.Code -eq 1)
Check 'reported as failed' ($r.Text -match 'Failed\s+CS2 shader files \(csgo\), 2 of 2')
Check 'files are still there' ((Count-Left $Shaders) -eq 2)

Write-Host 'Old CS2 folder without a Steam entry is not used'
Reset-Game
Remove-Item -LiteralPath $Manifest
$r = Invoke-Bat $Bat '/quiet'
Check 'exit code 3' ($r.Code -eq 3)
Check 'nothing deleted' ((Count-Left $Shaders) -eq 3 -and (Count-Cache) -eq 3)

Write-Host 'Asks for the folder when Steam does not know it'
$plain = "$Root\Manual ! & Co\steamapps\common\Counter-Strike Global Offensive"
New-Files "$plain\game\csgo\shaders_a", "$plain\game\core\shaders_b"
$r = Invoke-Bat $Bat '' "C:\Windows`r`n", "`"$plain\`"`r`n", 'xNx'
Check 'rejects a wrong folder' ($r.Text -match 'not the CS2 folder')
Check 'exit code 0' ($r.Code -eq 0)
Check 'chosen folder is cleared' ((Count-Left "$plain\game\csgo\shaders_a", "$plain\game\core\shaders_b") -eq 0)
Check 'other installation is untouched' ((Count-Left $Shaders) -eq 3)
$r = Invoke-Bat $Bat '' "`r`n", 'x'
Check 'Enter cancels with exit code 5' ($r.Code -eq 5 -and (Count-Left $Shaders) -eq 3)

Write-Host 'A game folder outside a Steam library has no Steam cache of its own'
$copy = "$Root\My Games\CS2"
$foreign = "$Root\shadercache\730\not-ours.bin"
New-Files "$copy\game\csgo\shaders_a", "$copy\game\core\shaders_b", $foreign
$r = Invoke-Bat $Bat '' "$copy`r`n", 'xNx'
Check 'exit code 0' ($r.Code -eq 0)
Check 'game folder is cleared' ((Count-Left "$copy\game\csgo\shaders_a", "$copy\game\core\shaders_b") -eq 0)
Check 'shadercache\730 two levels up is kept' (Test-Path -LiteralPath $foreign)
Check 'and is not listed' ($r.Text -notmatch 'cs2\\shadercache')

Write-Host 'Y asks Steam to check the files'
Reset-Game
$handler = 'HKCU:\Software\Classes\steam'
New-Item -Force "$handler\shell\open\command" | Out-Null
Set-ItemProperty $handler '(default)' 'URL:steam'
Set-ItemProperty $handler 'URL Protocol' ''
Set-ItemProperty "$handler\shell\open\command" '(default)' "`"$env:ComSpec`" /c echo %1>`"$env:RUNNER_TEMP\steam-link.txt`""
$r = Invoke-Bat $Bat '' 'xYx'
Start-Sleep 3
Remove-Item $handler -Recurse
Check 'exit code 0' ($r.Code -eq 0 -and $r.Text -match 'Steam was asked')
Check 'opens the validate link for CS2' ((Get-Content "$env:RUNNER_TEMP\steam-link.txt" -ErrorAction Ignore) -match 'steam://validate/730')

Write-Host 'Normal run lists the targets and asks first'
Reset-Game
$r = Invoke-Bat $Bat '' 'xNx'
Check 'exit code 0' ($r.Code -eq 0)
Check 'lists folders before the prompt' ($r.Text -match '(?s)This will clear:.*game\\csgo.*game\\core.*shadercache\\730.*Press any key to start.*Cleared')
Check 'offers the Steam check' ($r.Text -match 'Press Y')
Check 'shader files are gone' ((Count-Left $Shaders) -eq 0)

Write-Host 'Unknown arguments'
Reset-Game
foreach ($a in '/silent', '/quiet extra') {
    $r = Invoke-Bat $Bat $a
    Check "'$a' returns 5 and deletes nothing" ($r.Code -eq 5 -and (Count-Left $Shaders) -eq 3)
}

Write-Host 'Leaves an open Command Prompt as it was'
"@echo off`r`nchcp 850 >nul`r`ncall `"$Repo\$Bat`" /quiet >nul`r`necho code %ERRORLEVEL%`r`nchcp`r`n" | Set-Content "$Root\wrap.cmd" -NoNewline
$out = (cmd /d /c "$Root\wrap.cmd") -join "`n"
Check 'returns to the caller' ($out -match 'code 0')
Check 'code page is restored' ($out -match '850')

Complete-Tests
