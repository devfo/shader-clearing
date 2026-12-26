@echo off
setlocal EnableExtensions DisableDelayedExpansion

REM Empties the AMD shader caches and the Windows DirectX cache of the current user.
REM Windows, the driver and the games rebuild them when needed.
REM
REM /quiet  no prompts, for use by other programs
REM Exit codes: 0 finished, 1 something is left, 5 not started

set "SYS=%SystemRoot%\System32"
set "QUIET="
set "RC=0"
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
if not defined QUIET echo Clean AMD and Win Shaders
if not defined QUIET echo.

if not defined LOCALAPPDATA goto no_user_folder
if not exist "%LOCALAPPDATA%\" goto no_user_folder

if defined QUIET goto start
echo This will clear, in your AppData folder:
echo   - AMD DirectX cache: Local\AMD\DxCache
echo   - AMD DirectX cache (LocalLow): LocalLow\AMD\DxCache
echo   - AMD DirectX 12 cache: Local\AMD\DxcCache
echo   - AMD DirectX 9 cache: Local\AMD\DX9Cache
echo   - AMD Vulkan cache: Local\AMD\VkCache
echo   - AMD OpenGL cache: Local\AMD\GLCache
echo   - AMD OpenGL cache (OglCache): Local\AMD\OglCache
echo   - Windows DirectX cache: Local\D3DSCache
echo.
echo Please close all games first.
echo The first start of each game afterwards may be slower.
echo.
echo Press any key to start, or close this window to cancel.
pause >nul
echo.

:start
call :clean_cache "AMD DirectX cache" "AMD\DxCache"
call :clean_cache "AMD DirectX cache (LocalLow)" "..\LocalLow\AMD\DxCache"
call :clean_cache "AMD DirectX 12 cache" "AMD\DxcCache"
call :clean_cache "AMD DirectX 9 cache" "AMD\DX9Cache"
call :clean_cache "AMD Vulkan cache" "AMD\VkCache"
call :clean_cache "AMD OpenGL cache" "AMD\GLCache"
call :clean_cache "AMD OpenGL cache (OglCache)" "AMD\OglCache"
set "GPU_MISSING=%N_MISSING%"
call :clean_cache "Windows DirectX cache" "D3DSCache"

echo.
echo Done: %N_CLEARED% cleared, %N_MISSING% not found, %N_INUSE% in use, %N_FAILED% failed.
if "%GPU_MISSING%"=="7" echo No AMD shader cache was found. That is normal without an AMD card.
if not "%N_INUSE%"=="0" echo To clear the rest, restart the PC and run this again. Windows itself may
if not "%N_INUSE%"=="0" echo keep a few files open.
if not "%N_FAILED%"=="0" echo Windows did not allow deleting some files.
if not "%N_INUSE%%N_FAILED%"=="00" set "RC=1"
goto finish

:no_user_folder
echo Windows did not provide your user folder (LOCALAPPDATA), so nothing was deleted.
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

REM Empties one cache folder but keeps the folder itself.
REM %1 is the name to show, %2 the folder below LOCALAPPDATA.
:clean_cache
set "NAME=%~1"
set "TARGET=%LOCALAPPDATA%\%~2"
call :count_files
set "BEFORE=%COUNT%"
if "%BEFORE%"=="0" goto report_missing
del /f /q /a "%TARGET%\*" >nul 2>&1
REM "for /d" skips hidden folders, so make them visible first.
"%SYS%\attrib.exe" -h -s "%TARGET%\*" /d >nul 2>&1
for /d %%D in ("%TARGET%\*") do rd /s /q "%%D" >nul 2>&1
call :count_files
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

:count_files
set "COUNT=0"
for /f "delims=" %%F in ('dir /s /b /a-d "%TARGET%\*" 2^>nul') do set /a COUNT+=1
exit /b 0
