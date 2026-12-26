@echo off
setlocal EnableExtensions DisableDelayedExpansion

REM Runs Windows Disk Cleanup with preset 99. The preset is meant to hold only
REM "DirectX Shader Cache". If it does not exist yet, the script helps to create it.
REM
REM /quiet  no prompts, for use by other programs
REM Exit codes: 0 Disk Cleanup has finished, 4 preset 99 is missing, 5 not started

set "SYS=%SystemRoot%\System32"
set "POWERSHELL=%SYS%\WindowsPowerShell\v1.0\powershell.exe"
set "PRESETS=HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches"
set "QUIET="
set "RC=0"

if "%~1"=="" goto args_ok
if /i not "%~1"=="/quiet" goto bad_argument
if not "%~2"=="" goto bad_argument
set "QUIET=1"
:args_ok

if not defined QUIET echo.
if not defined QUIET echo Clean DirectX Shader with Disk-Cleanup
if not defined QUIET echo.

if not exist "%SYS%\cleanmgr.exe" goto no_cleanmgr

call :check_preset
if defined PRESET goto preset_ok
if defined QUIET goto no_preset
call :create_preset
if not defined PRESET goto no_preset
:preset_ok

if defined QUIET goto start
echo Disk Cleanup preset 99 will clear these items:
call :list_preset
echo.
echo It should list only "D3D Shader Cache". Anything else on the list is cleaned too.
echo To change the preset, run this as administrator: cleanmgr /sageset:99
echo Windows runs the preset on every drive, not only C:.
echo.
echo Please close all games first.
echo The first start of each game afterwards may be slower.
echo.
echo Press any key to start, or close this window to cancel.
pause >nul
echo.
echo Disk Cleanup is running. This can take a few minutes.

:start
call :run_cleanup
if errorlevel 1 goto not_started
if not defined QUIET echo.
echo Disk Cleanup has finished.
goto finish

:not_started
echo Disk Cleanup could not be started, so nothing was deleted.
set "RC=5"
goto finish

:no_cleanmgr
echo Disk Cleanup is not available on this PC, so nothing was deleted.
set "RC=5"
goto finish

:no_preset
echo Disk Cleanup preset 99 is not set up, so nothing was deleted.
if defined QUIET echo Run this script once without /quiet to set it up.
set "RC=4"
goto finish

:bad_argument
echo Unknown argument, so nothing was deleted. The only option is /quiet.
exit /b 5

:finish
if defined QUIET exit /b %RC%
echo.
echo Press any key to close.
pause >nul
exit /b %RC%


REM ---- Helpers ----

REM Starts Disk Cleanup and waits until it has ended.
REM Windows has a fault: Disk Cleanup can stay open when it is done, until the mouse moves over it.
REM Sending its window an empty message every two seconds has the same effect.
:run_cleanup
set "PS=try { $p = Start-Process -FilePath $env:SystemRoot\System32\cleanmgr.exe -ArgumentList '/sagerun:99' -PassThru -ErrorAction Stop } catch { exit 1 };"
set "PS=%PS% try { Add-Type -Namespace Cleaner -Name Window -ErrorAction Stop -MemberDefinition '[DllImport(\"user32.dll\")] public static extern bool PostMessage(IntPtr window, uint message, IntPtr w, IntPtr l);' } catch { };"
set "PS=%PS% while (-not $p.WaitForExit(2000)) { $p.Refresh(); try { [void][Cleaner.Window]::PostMessage($p.MainWindowHandle, 0, [IntPtr]::Zero, [IntPtr]::Zero) } catch { } };"
"%POWERSHELL%" -NoProfile -Command "%PS% exit 0" >nul 2>&1 <nul
exit /b %ERRORLEVEL%

REM Sets PRESET if at least one item is ticked in preset 99 (value 2).
:check_preset
set "PRESET="
for /f "tokens=1,3" %%A in ('%SYS%\reg.exe query "%PRESETS%" /s /v StateFlags0099 2^>nul') do if "%%A"=="StateFlags0099" if "%%B"=="0x2" set "PRESET=1"
exit /b 0

REM reg.exe prints the name of each item on the line above its value.
:list_preset
set "KEY="
for /f "delims=" %%L in ('%SYS%\reg.exe query "%PRESETS%" /s /v StateFlags0099 2^>nul') do (
    set "LINE=%%L"
    call :list_line
)
exit /b 0
:list_line
if "%LINE:~0,5%"=="HKEY_" set "KEY=%LINE%"
if "%LINE:~0,5%"=="HKEY_" exit /b 0
for /f "tokens=1,3" %%A in ("%LINE%") do if "%%A"=="StateFlags0099" if "%%B"=="0x2" for %%K in ("%KEY%") do echo   - %%~nxK
exit /b 0

:create_preset
echo Disk Cleanup needs a one-time setup, called preset 99.
echo.
echo A window with a list will open. Tick only "DirectX Shader Cache", untick
echo everything else and click OK.
echo.
echo Windows stores the preset for the whole PC, so it will ask for administrator
echo rights for this step.
echo.
echo Press any key to open the window, or close this window to cancel.
pause >nul
echo.
"%POWERSHELL%" -NoProfile -Command "Start-Process -FilePath $env:SystemRoot\System32\cleanmgr.exe -ArgumentList '/sageset:99' -Verb RunAs -Wait" >nul 2>&1 <nul
call :check_preset
if defined PRESET exit /b 0
echo When you have clicked OK in that window, press any key here.
pause >nul
echo.
call :check_preset
exit /b 0
