@echo off
setlocal EnableExtensions DisableDelayedExpansion

REM Clears the shaders_* files in CS2's csgo and core folders, and Steam's shader cache for CS2.
REM The shaders_* files are game files, so Steam has to restore them before the next match.
REM
REM /quiet  no prompts, for use by other programs
REM Exit codes: 0 finished, 1 something is left, 2 CS2 is running, 3 CS2 not found, 5 not started

set "SYS=%SystemRoot%\System32"
set "QUIET="
set "RC=0"
set "GAME="
set "VERIFY="
set "N_CLEARED=0"
set "N_MISSING=0"
set "N_INUSE=0"
set "N_FAILED=0"

if "%~1"=="" goto args_ok
if /i not "%~1"=="/quiet" goto bad_argument
if not "%~2"=="" goto bad_argument
set "QUIET=1"
:args_ok

if not defined QUIET echo.
if not defined QUIET echo Clean CS2 Shaders
if not defined QUIET echo.

call :check_running
if defined RUNNING goto still_running
if not defined CHECKED goto check_failed

call :find_game
if defined GAME goto game_found
if defined QUIET goto not_found
call :ask_game
if not defined GAME goto cancelled
:game_found

REM Steam keeps the cache in the library of the game. Older ones can be left in the Steam folder.
REM Only a game folder inside steamapps\common belongs to a library. A copy elsewhere has no cache.
set "CACHE="
for %%P in ("%GAME%\..") do set "PARENT=%%~nxP"
for %%P in ("%GAME%\..\..") do set "PARENT=%%~nxP\%PARENT%"
if /i "%PARENT%"=="steamapps\common" for %%P in ("%GAME%\..\..\shadercache\730") do set "CACHE=%%~fP"
set "CACHE2="
if defined STEAMDIR set "CACHE2=%STEAMDIR%\steamapps\shadercache\730"
if /i "%CACHE2%"=="%CACHE%" set "CACHE2="
if defined CACHE2 if not exist "%CACHE2%\" set "CACHE2="

if defined QUIET goto start
echo This will clear:
for %%P in ("%GAME%") do echo   - shaders_* files in %%~P\game\csgo
for %%P in ("%GAME%") do echo   - shaders_* files in %%~P\game\core
if defined CACHE for %%P in ("%CACHE%") do echo   - everything in %%~P
if defined CACHE2 for %%P in ("%CACHE2%") do echo   - everything in %%~P
echo.
echo Please close CS2 first.
echo The shaders_* files are game files. Steam must check the game afterwards and
echo will download about 1.5 GB, every time you use this script.
echo.
echo Press any key to start, or close this window to cancel.
pause >nul
echo.

REM CS2 may have been started while the prompt was open.
call :check_running
if defined RUNNING goto still_running
if not defined CHECKED goto check_failed

:start
set "NAME=CS2 shader files (csgo)"
set "TARGET=%GAME%\game\csgo"
call :clean_game_folder
set "NAME=CS2 shader files (core)"
set "TARGET=%GAME%\game\core"
call :clean_game_folder
set "NAME=Steam shader cache for CS2"
set "TARGET=%CACHE%"
if defined CACHE call :clean_cache
set "NAME=Steam shader cache for CS2 (Steam folder)"
set "TARGET=%CACHE2%"
if defined CACHE2 call :clean_cache

echo.
echo Done: %N_CLEARED% cleared, %N_MISSING% not found, %N_INUSE% in use, %N_FAILED% failed.
if not "%N_INUSE%"=="0" echo To clear the rest, restart the PC and run this again.
if not "%N_FAILED%"=="0" echo Windows did not allow deleting some files. To clear them, right-click this
if not "%N_FAILED%"=="0" echo script and choose "Run as administrator".
if not "%N_INUSE%%N_FAILED%"=="00" set "RC=1"

if not defined VERIFY goto finish
echo.
echo NEXT STEP, needed before you play:
echo Steam ^> CS2 ^> Properties ^> Installed Files ^> Verify integrity of game files
if defined QUIET goto finish
echo.
echo Press Y to ask Steam to start this check now, or N to do it yourself later.
"%SYS%\choice.exe" /c YN /n
if not "%ERRORLEVEL%"=="1" goto finish
start "" "steam://validate/730"
echo.
echo Steam was asked to check CS2. If nothing happens in Steam, use the steps above.
goto finish

:still_running
echo CS2 is still running, so nothing was deleted.
echo Please close CS2 and run this script again.
set "RC=2"
goto finish

:check_failed
echo Windows could not tell whether CS2 is running, so nothing was deleted.
set "RC=5"
goto finish

:not_found
echo CS2 was not found through Steam, so nothing was deleted.
set "RC=3"
goto finish

:cancelled
echo.
echo No CS2 folder was given, so nothing was deleted.
set "RC=5"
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

REM The full list contains tasklist itself. If that is missing, the check did not work.
:check_running
set "RUNNING="
set "CHECKED="
for /f "tokens=1 delims=," %%P in ('%SYS%\tasklist.exe /fo csv /nh 2^>nul') do (
    if /i "%%~P"=="tasklist.exe" set "CHECKED=1"
    if /i "%%~P"=="cs2.exe" set "RUNNING=1"
)
exit /b 0

REM Sets GAME to the CS2 folder and STEAMDIR to the Steam folder, if they can be found.
REM Steam stores its library list as UTF-8, so the code page is switched while reading.
:find_game
set "OLDCP="
for /f "tokens=2 delims=:" %%C in ('%SYS%\chcp.com') do set "OLDCP=%%C"
if defined OLDCP set "OLDCP=%OLDCP: =%"
if defined OLDCP set "OLDCP=%OLDCP:.=%"
if defined OLDCP "%SYS%\chcp.com" 65001 >nul

set "STEAMDIR="
set "STEAM="
for /f "tokens=2,*" %%A in ('%SYS%\reg.exe query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul') do if "%%A"=="REG_SZ" set "STEAM=%%B"
call :read_libraries
set "STEAM="
for /f "tokens=2,*" %%A in ('%SYS%\reg.exe query "HKLM\SOFTWARE\WOW6432Node\Valve\Steam" /v InstallPath 2^>nul') do if "%%A"=="REG_SZ" set "STEAM=%%B"
call :read_libraries
set "STEAM=%ProgramFiles(x86)%\Steam"
call :read_libraries

if defined OLDCP "%SYS%\chcp.com" %OLDCP% >nul
exit /b 0

REM Checks the Steam folder itself and every library in libraryfolders.vdf.
:read_libraries
if defined GAME exit /b 0
if not defined STEAM exit /b 0
set "STEAM=%STEAM:/=\%"
if not exist "%STEAM%\" exit /b 0
set "STEAMDIR=%STEAM%"
set "LIB=%STEAM%"
call :check_library
if not exist "%STEAM%\config\libraryfolders.vdf" exit /b 0
for /f "usebackq tokens=1,*" %%A in ("%STEAM%\config\libraryfolders.vdf") do (
    if /i "%%~A"=="path" set "LIB=%%~B"
    call :check_library
)
exit /b 0

REM The appmanifest shows that CS2 is installed here and not just an old leftover folder.
:check_library
if defined GAME exit /b 0
if not defined LIB exit /b 0
set "LIB=%LIB:\\=\%"
if "%LIB:~-1%"=="\" set "LIB=%LIB:~0,-1%"
if not exist "%LIB%\steamapps\appmanifest_730.acf" exit /b 0
if not exist "%LIB%\steamapps\common\Counter-Strike Global Offensive\game\csgo\" exit /b 0
set "GAME=%LIB%\steamapps\common\Counter-Strike Global Offensive"
exit /b 0

:ask_game
echo CS2 was not found through Steam.
echo In Steam, right-click CS2 ^> Manage ^> Browse local files, and copy the path
echo of the folder that opens. It ends with "Counter-Strike Global Offensive".
:ask_again
echo.
set "ANSWER="
set /p "ANSWER=Paste the folder here, or press Enter to cancel: "
if not defined ANSWER exit /b 0
set "ANSWER=%ANSWER:"=%"
if not defined ANSWER exit /b 0
if "%ANSWER:~-1%"=="\" set "ANSWER=%ANSWER:~0,-1%"
if not defined ANSWER goto wrong_folder
if not exist "%ANSWER%\game\csgo\" goto wrong_folder
if not exist "%ANSWER%\game\core\" goto wrong_folder
for %%P in ("%ANSWER%") do set "GAME=%%~fP"
echo.
exit /b 0
:wrong_folder
echo That is not the CS2 folder: game\csgo and game\core were not found in it.
goto ask_again

REM Deletes shaders_* in TARGET. VERIFY is set when game files are missing afterwards.
:clean_game_folder
call :count_game_files
set "BEFORE=%COUNT%"
if "%BEFORE%"=="0" set "VERIFY=1"
if "%BEFORE%"=="0" goto report_missing
del /f /q /a "%TARGET%\shaders_*" >nul 2>&1
call :count_game_files
if not "%COUNT%"=="%BEFORE%" set "VERIFY=1"
goto report

:count_game_files
set "COUNT=0"
for /f "delims=" %%F in ('dir /b /a-d "%TARGET%\shaders_*" 2^>nul') do set /a COUNT+=1
exit /b 0

REM Empties TARGET but keeps the folder itself.
:clean_cache
call :count_all_files
set "BEFORE=%COUNT%"
if "%BEFORE%"=="0" goto report_missing
del /f /q /a "%TARGET%\*" >nul 2>&1
REM "for /d" skips hidden folders, so make them visible first.
"%SYS%\attrib.exe" -h -s "%TARGET%\*" /d >nul 2>&1
for /d %%D in ("%TARGET%\*") do rd /s /q "%%D" >nul 2>&1
call :count_all_files
goto report

:count_all_files
set "COUNT=0"
for /f "delims=" %%F in ('dir /s /b /a-d "%TARGET%\*" 2^>nul') do set /a COUNT+=1
exit /b 0

REM Prints the result line for NAME from what is really left in TARGET.
:report
if "%COUNT%"=="0" goto report_cleared
REM If a new file can be written here, access is allowed and the leftovers must be in use.
set "PROBE=%TARGET%\cleaner_test_%RANDOM%.tmp"
if exist "%PROBE%" goto report_in_use
(echo test>"%PROBE%") 2>nul
if not exist "%PROBE%" goto report_failed
del /f /q "%PROBE%" >nul 2>&1
:report_in_use
set /a N_INUSE+=1
echo   In use      %NAME%, %COUNT% of %BEFORE% files left
exit /b 0
:report_failed
set /a N_FAILED+=1
echo   Failed      %NAME%, %COUNT% of %BEFORE% files left
exit /b 0
:report_missing
set /a N_MISSING+=1
echo   Not found   %NAME%
exit /b 0
:report_cleared
set /a N_CLEARED+=1
echo   Cleared     %NAME%
exit /b 0
