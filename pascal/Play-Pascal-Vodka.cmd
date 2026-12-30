@echo off
setlocal
title Pascal Vodka Continued
rem Launcher for Pascal Vodka Continued (GTX 10 / Pascal fork of Vodka Continued).
rem Keep this file next to pascal-vodka-continued.exe, d3d12.dll, meshemu\, D3D12\, fsr\ and shader-replace\.
rem First run asks for the game folder and input mode (QWERTY + Controller / Controller only),
rem saving them in config-pascal-vodka.cmd (delete that file to reconfigure).
rem Graphics, display, resolution, upscaler, overlay and prompts are managed in-game via F10 (settings.ini).
rem Optional arguments:
rem   precompile  -> pre-compiles previously seen pipelines and exits
rem   dred        -> enables DRED for GPU crash diagnostics (~25%% lower FPS)
set "VODKA_ROOT=%~dp0"
if "%VODKA_ROOT:~-1%"=="\" set "VODKA_ROOT=%VODKA_ROOT:~0,-1%"
if not exist "%VODKA_ROOT%\config-pascal-vodka.cmd" if exist "%VODKA_ROOT%\config-gtx10.cmd" (
  move /y "%VODKA_ROOT%\config-gtx10.cmd" "%VODKA_ROOT%\config-pascal-vodka.cmd" >nul
)
if not exist "%VODKA_ROOT%\config-pascal-vodka.cmd" call :configure || exit /b 1
call "%VODKA_ROOT%\config-pascal-vodka.cmd"

rem Backward-compatible aliases for older config-gtx10.cmd files
if not defined PASCAL_GAME if defined GTX10_GAME set "PASCAL_GAME=%GTX10_GAME%"
if not defined PASCAL_GAME if defined GTX10_JEU set "PASCAL_GAME=%GTX10_JEU%"
if not defined PASCAL_CONTROLS if defined GTX10_CONTROLS set "PASCAL_CONTROLS=%GTX10_CONTROLS%"
if not defined PASCAL_CONTROLS if defined GTX10_CLAVIER set "PASCAL_CONTROLS=%GTX10_CLAVIER%"
if not defined PASCAL_ADAPTER if defined GTX10_ADAPTER set "PASCAL_ADAPTER=%GTX10_ADAPTER%"
if not defined PASCAL_CONSOLE if defined GTX10_CONSOLE set "PASCAL_CONSOLE=%GTX10_CONSOLE%"
if not defined PASCAL_SKIP_INTRO if defined GTX10_SKIP_INTRO set "PASCAL_SKIP_INTRO=%GTX10_SKIP_INTRO%"
if not defined PASCAL_EXPOSURE if defined GTX10_EXPOSURE set "PASCAL_EXPOSURE=%GTX10_EXPOSURE%"
if not defined PASCAL_GAME_LANGUAGE if defined GTX10_GAME_LANGUAGE set "PASCAL_GAME_LANGUAGE=%GTX10_GAME_LANGUAGE%"
if not defined PASCAL_NO_TREES if defined GTX10_NO_TREES set "PASCAL_NO_TREES=%GTX10_NO_TREES%"
if not defined PASCAL_NO_TREES if defined GTX10_SEM_ARVORES set "PASCAL_NO_TREES=%GTX10_SEM_ARVORES%"
if not defined PASCAL_THREADS_MENU if defined GTX10_THREADS_MENU set "PASCAL_THREADS_MENU=%GTX10_THREADS_MENU%"
if not defined PASCAL_SHADOWS if defined GTX10_SHADOWS set "PASCAL_SHADOWS=%GTX10_SHADOWS%"
if not defined PASCAL_SHADOWS if defined GTX10_OMBRES set "PASCAL_SHADOWS=%GTX10_OMBRES%"
if not defined PASCAL_CACHE_DIR if defined GTX10_CACHE_DIR set "PASCAL_CACHE_DIR=%GTX10_CACHE_DIR%"
if not defined PASCAL_DATA_DIR if defined GTX10_DATA_DIR set "PASCAL_DATA_DIR=%GTX10_DATA_DIR%"

if not defined PASCAL_CONTROLS set "PASCAL_CONTROLS=qwerty"
if not defined PASCAL_THREADS_MENU set "PASCAL_THREADS_MENU=6"
if not defined PASCAL_CONSOLE set "PASCAL_CONSOLE=series-s"
if not defined PASCAL_SKIP_INTRO set "PASCAL_SKIP_INTRO=1"
if not defined PASCAL_EXPOSURE set "PASCAL_EXPOSURE=0.35"
if not defined PASCAL_ADAPTER set "PASCAL_ADAPTER=GTX 10"

set "LARP_GAME_EXE=%PASCAL_GAME%\game_scarlett_master.exe"
if not exist "%LARP_GAME_EXE%" (
  echo Game executable not found: "%LARP_GAME_EXE%"
  echo Delete config-pascal-vodka.cmd and run Play-Pascal-Vodka.cmd again to reconfigure.
  pause
  exit /b 1
)
set "VODKA_EXE=%VODKA_ROOT%\pascal-vodka-continued.exe"
if not exist "%VODKA_EXE%" (
  echo pascal-vodka-continued.exe not found in "%VODKA_ROOT%".
  pause
  exit /b 1
)
if not exist "%VODKA_ROOT%\d3d12.dll" (
  echo WARNING: d3d12.dll ^(meshemu^) not found next to pascal-vodka-continued.exe!
  echo Pascal ^(GTX 10^) GPUs require d3d12.dll and the meshemu\ folder to emulate mesh shaders.
  pause
  exit /b 1
)

echo First launch compiles pipelines for your GTX 10 card ^(once, can take 30 min to 2.5 hours^).
echo Leave it running, then press Enter at the profile screen.

rem Detect whether this folder lives inside a source tree (.larp-root).
rem Runtime caches/data stay outside the Git repository.
set "IN_REPO="
set "_CHECK=%VODKA_ROOT%"
:check_repo
if exist "%_CHECK%\.larp-root" (
  set "IN_REPO=1"
  goto :check_repo_done
)
set "_PARENT="
for %%I in ("%_CHECK%\..") do set "_PARENT=%%~fI"
if not defined _PARENT goto :check_repo_done
if "%_PARENT:~-1%"=="\" if not "%_PARENT:~1%"==":\" set "_PARENT=%_PARENT:~0,-1%"
if /i "%_PARENT%"=="%_CHECK%" goto :check_repo_done
set "_CHECK=%_PARENT%"
goto :check_repo
:check_repo_done
set "_CHECK="
set "_PARENT="

if defined IN_REPO (
  set "RUNTIME_BASE=%LOCALAPPDATA%\pascal-vodka-continued"
  echo Source tree detected: storing cache, saves and logs in "%LOCALAPPDATA%\pascal-vodka-continued".
) else (
  set "RUNTIME_BASE=%VODKA_ROOT%"
)

if defined PASCAL_CACHE_DIR (
  set "LARP_CACHE_DIR=%PASCAL_CACHE_DIR%"
) else (
  set "LARP_CACHE_DIR=%RUNTIME_BASE%\cache"
)
if defined PASCAL_DATA_DIR (
  set "LARP_DATA_DIR=%PASCAL_DATA_DIR%"
) else (
  set "LARP_DATA_DIR=%RUNTIME_BASE%\data"
)
set "LOG_DIR=%RUNTIME_BASE%\logs"

rem Select the Pascal GPU (e.g. GTX 10 / 1080 Ti).
rem Resolution, window mode, upscaler, sharpening and perf overlay are controlled in F10 (settings.ini)
rem unless explicitly overridden in config-pascal-vodka.cmd.
set "LARP_ADAPTER=%PASCAL_ADAPTER%"
set "LARP_GAME_DIR=%PASCAL_GAME%"
if defined PASCAL_DISPLAY_MODE set "LARP_DISPLAY_MODE=%PASCAL_DISPLAY_MODE%"
if defined PASCAL_RESOLUTION set "LARP_RESOLUTION=%PASCAL_RESOLUTION%"
if defined PASCAL_GAME_LANGUAGE set "LARP_GAME_LANGUAGE=%PASCAL_GAME_LANGUAGE%"

rem Controls: QWERTY keyboard + mouse alongside controller (auto-switching prompts), or controller only (pad)
if /i not "%PASCAL_CONTROLS%"=="pad" (
  set "LARP_MNK_BINDINGS=%VODKA_ROOT%\controls-qwerty.ini"
)

rem 34 heaviest mesh programs left out by default (foliage/fire/trails).
rem On a GTX 1080 Ti you can set PASCAL_NO_TREES=0 in config-pascal-vodka.cmd to keep trees/foliage.
if not "%PASCAL_NO_TREES%"=="0" (
  set "LARP_LEAVE_OUT=731a39171b568298,0689ff63c4110813,0bd4d80ad23b106b,0f50af1be3633c5d,0f879447719307b5,1b452f915a65af31,1da5c48360826443,1fa93fcea4869fa8,21bd00836e1dfae5,2261729d62078bd2,2eae3bf926b79044,42b6510162772158,43f1eb1e02831859,45f081396c2c59ba,5611868d96681884,65f77591e75b781c,66516eaaae261850,89a622617919c92a,93b71ecaee341239,969b0dc13fe4d6a0,99f5de5ca3f68845,adc5c689b0552cc2,b70dfc8aaa0649f6,cf9a75aeef0b1088,d1851dbae229da40,d62bc405f614313a,d9b6b0349db3f236,e448056c76f7cba9,e4bb2bfc0f37588a,f607be37ee4fba77,f9c79a2d484bd75a,fca4fd326dbece4d,fcb7cd662bb7c0fb,ff2afa5e9a460ff0"
)

rem Upscaler runtime path (FSR 3.1; active upscaler/mode/sharpening are editable in F10)
set "LARP_FSR_PATH=%VODKA_ROOT%\fsr"

rem No hardware ray tracing on Pascal: all ray queries miss cleanly
set "LARP_RT=off"
set "LARP_RT_MISS=1"
rem 3 RT indirect-lighting shaders that cause bright speckle artifacts indoors
set "LARP_SKIP_PIPELINES=f22a76fcb967ee59,b58eb3ca6ee46427,f607780aa8e502d0"

rem Replacement shaders folder
set "LARP_SHADER_REPLACE=%VODKA_ROOT%\shader-replace"

rem Compilation threads: 2 in gameplay (avoids Pascal driver hangs), more at the menu
set "LARP_PRELOAD_THREADS=2"
set "LARP_PRELOAD_THREADS_MENU=%PASCAL_THREADS_MENU%"
rem Asynchronous mesh pipeline compilation (avoids 1-3s hitches)
set "LARP_ASYNC_MESH=20"
rem Optional: skip far sun shadow mesh draws (set PASCAL_SHADOWS=far in config-pascal-vodka.cmd)
if defined PASCAL_SHADOWS set "LARP_SKIP_SHADOW_MESH=%PASCAL_SHADOWS%"

if /i "%~1"=="precompile" set "LARP_PRELOAD=1"
if /i "%~1"=="dred" set "LARP_D3D12_DRED=1"

rem Indirect-lighting stand-in (ambient.rs) + soft-shoulder exposure
set "LARP_EXPOSURE=%PASCAL_EXPOSURE%"
set "LARP_EXPOSURE_SOFT=1"
set "LARP_AMBIENT=0.8"
set "LARP_AMBIENT_ASIDE=1"
set "LARP_AMBIENT_LIVE=%VODKA_ROOT%\ambient-live.txt"
if not exist "%VODKA_ROOT%\ambient-live.txt" copy /y "%VODKA_ROOT%\ambient-live-default.txt" "%VODKA_ROOT%\ambient-live.txt" >nul

rem Seed recommended Pascal settings.ini only if one does not exist yet
if not exist "%LARP_DATA_DIR%\7952987A\settings.ini" (
  mkdir "%LARP_DATA_DIR%\7952987A" 2>nul
  copy /y "%VODKA_ROOT%\settings-pascal-vodka.ini" "%LARP_DATA_DIR%\7952987A\settings.ini" >nul
)
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%" 2>nul

rem Promote mesh pairs seen in previous sessions to the fast "corner" path
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%VODKA_ROOT%\meshemu-corner-update.ps1"

pushd "%VODKA_ROOT%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$log = Join-Path $env:LOG_DIR ('pascal-vodka-{0:yyyyMMdd-HHmmss}.log' -f (Get-Date)); Write-Host ('Log: ' + $log); $a = @('run', $env:LARP_GAME_EXE, '--console', $env:PASCAL_CONSOLE, '--execute'); if ($env:PASCAL_SKIP_INTRO -ne '0') { $a += '--', '-skipToIIS' }; & $env:VODKA_EXE @a 2>&1 | ForEach-Object -Begin { $w = New-Object IO.StreamWriter($log, $false, (New-Object Text.UTF8Encoding($false))); $w.AutoFlush = $true } -Process { $s = [string]$_; $w.WriteLine($s); $s } -End { $w.Close() }; exit $LASTEXITCODE"
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" pause
exit /b %RC%

:configure
echo.
echo  === Pascal Vodka Continued: First-Time Setup ===
echo.
set "GAME_DIR="
set /p "GAME_DIR=Game folder containing game_scarlett_master.exe (you can drag and drop it here): "
if not defined GAME_DIR ( echo No folder provided. & pause & exit /b 1 )
set "GAME_DIR=%GAME_DIR:"=%"
if "%GAME_DIR:~-1%"=="\" set "GAME_DIR=%GAME_DIR:~0,-1%"
if not exist "%GAME_DIR%\game_scarlett_master.exe" ( echo game_scarlett_master.exe not found in "%GAME_DIR%" & pause & exit /b 1 )
echo.
choice /c QC /t 15 /d Q /m "Controls: [Q]WERTY + Controller (auto prompts), [C]ontroller only (default Q in 15s)"
if errorlevel 2 ( set "CTRL=pad" ) else ( set "CTRL=qwerty" )
> "%VODKA_ROOT%\config-pascal-vodka.cmd" (
  echo rem Pascal Vodka Continued configuration ^(delete this file to reconfigure^).
  echo set "PASCAL_GAME=%GAME_DIR%"
  echo set "PASCAL_CONTROLS=%CTRL%"
  echo set "PASCAL_ADAPTER=GTX 10"
  echo set "PASCAL_CONSOLE=series-s"
  echo rem Leave display mode and resolution empty to manage them directly inside F10 ^(settings.ini^).
  echo set "PASCAL_DISPLAY_MODE="
  echo set "PASCAL_RESOLUTION="
  echo rem 1 = skip intro videos ^(-skipToIIS^); 0 = show intro videos.
  echo set "PASCAL_SKIP_INTRO=1"
  echo set "PASCAL_EXPOSURE=0.35"
  echo rem Leave empty to follow Windows system language ^(or set e.g. pt-BR / en-US^).
  echo set "PASCAL_GAME_LANGUAGE="
  echo rem 1 = drop 34 heavy mesh shaders ^(foliage/fire^); 0 = keep trees/foliage ^(worth trying on GTX 1080 Ti^).
  echo set "PASCAL_NO_TREES=1"
  echo rem Compilation threads on first launch: lower to 2 if the driver hangs.
  echo set "PASCAL_THREADS_MENU=6"
  echo rem Optional: set to far to skip distant sun shadow mesh draws ^(+3%% FPS^).
  echo set "PASCAL_SHADOWS="
)
echo Setup saved to config-pascal-vodka.cmd ^(delete it to reconfigure^).
exit /b 0
