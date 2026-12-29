@echo off
setlocal
title Vodka Continued - Pack GTX10 (NVIDIA Pascal / GTX 10)
rem Launcher do fork Pascal GTX 10 do Vodka Continued.
rem Coloque este arquivo na mesma pasta de vodka-continued.exe, d3d12.dll, meshemu\, D3D12\, fsr\ e shader-replace\.
rem Primeiro uso: pergunta pasta do jogo, controles (QWERTY / AZERTY / Controle) e idioma (PT / EN),
rem salvando em config-gtx10.cmd (apague o arquivo para reconfigurar).
rem Argumentos opcionais:
rem   precompile  -> pre-compila os pipelines ja vistos e encerra
rem   dred        -> ativa DRED para diagnostico de crash GPU (~25%% menos FPS)
set "VODKA_ROOT=%~dp0"
if "%VODKA_ROOT:~-1%"=="\" set "VODKA_ROOT=%VODKA_ROOT:~0,-1%"
if not exist "%VODKA_ROOT%\config-gtx10.cmd" call :configurer || exit /b 1
call "%VODKA_ROOT%\config-gtx10.cmd"

if not defined GTX10_THREADS_MENU set "GTX10_THREADS_MENU=6"
if not defined GTX10_CONSOLE set "GTX10_CONSOLE=series-s"
if not defined GTX10_DISPLAY_MODE set "GTX10_DISPLAY_MODE=windowed"
if not defined GTX10_RESOLUTION set "GTX10_RESOLUTION=1920x1080"
if not defined GTX10_EXPOSURE set "GTX10_EXPOSURE=0.5"
if not defined GTX10_ADAPTER set "GTX10_ADAPTER=GTX 10"

set "LARP_GAME_EXE=%GTX10_JEU%\game_scarlett_master.exe"
if not exist "%LARP_GAME_EXE%" (
  echo Jogo nao encontrado / Game not found: "%LARP_GAME_EXE%"
  echo Apague config-gtx10.cmd e execute novamente / Delete config-gtx10.cmd and run again.
  pause
  exit /b 1
)
if not exist "%VODKA_ROOT%\vodka-continued.exe" (
  echo vodka-continued.exe nao encontrado em "%VODKA_ROOT%".
  pause
  exit /b 1
)
if not exist "%VODKA_ROOT%\d3d12.dll" (
  echo AVISO / WARNING: d3d12.dll ^(meshemu^) nao encontrado ao lado de vodka-continued.exe!
  echo Placas GTX 10 precisam do d3d12.dll e da pasta meshemu\ para emular mesh shaders.
  pause
  exit /b 1
)

if /i "%GTX10_LANGUE%"=="en" (
  echo First start: Vodka Continued compiles pipelines for your GTX 10 card ^(30 min to 2.5 hours, once^).
  echo Leave it running, then press Enter at the profile screen.
) else (
  echo Primeiro inicio: o Vodka Continued compila os pipelines para sua GTX 10 ^(30 min a 2h30, apenas uma vez^).
  echo Aguarde concluir e pressione Enter na tela de perfil.
)

rem Seleciona a GPU Pascal (ex: GTX 10 / 1080 Ti)
set "LARP_ADAPTER=%GTX10_ADAPTER%"
set "LARP_GAME_DIR=%GTX10_JEU%"
if defined GTX10_DISPLAY_MODE set "LARP_DISPLAY_MODE=%GTX10_DISPLAY_MODE%"
set "LARP_RESOLUTION=%GTX10_RESOLUTION%"

rem Controles: QWERTY, AZERTY ou controle (pad)
if /i not "%GTX10_CLAVIER%"=="pad" (
  set "LARP_CONTROLS=mnk"
  set "LARP_MNK_BINDINGS=%VODKA_ROOT%\controls-%GTX10_CLAVIER%.ini"
  set "LARP_PROMPTS=keys"
)

rem 34 programas mesh mais pesados descartados por padrao (folhagens/fogo/rastro).
rem Na GTX 1080 Ti voce pode definir GTX10_SEM_ARVORES=0 em config-gtx10.cmd para reativar arvores/folhas.
if not "%GTX10_SEM_ARVORES%"=="0" (
  set "LARP_LEAVE_OUT=731a39171b568298,0689ff63c4110813,0bd4d80ad23b106b,0f50af1be3633c5d,0f879447719307b5,1b452f915a65af31,1da5c48360826443,1fa93fcea4869fa8,21bd00836e1dfae5,2261729d62078bd2,2eae3bf926b79044,42b6510162772158,43f1eb1e02831859,45f081396c2c59ba,5611868d96681884,65f77591e75b781c,66516eaaae261850,89a622617919c92a,93b71ecaee341239,969b0dc13fe4d6a0,99f5de5ca3f68845,adc5c689b0552cc2,b70dfc8aaa0649f6,cf9a75aeef0b1088,d1851dbae229da40,d62bc405f614313a,d9b6b0349db3f236,e448056c76f7cba9,e4bb2bfc0f37588a,f607be37ee4fba77,f9c79a2d484bd75a,fca4fd326dbece4d,fcb7cd662bb7c0fb,ff2afa5e9a460ff0"
)

rem Upscaler FSR 3.1 (AMD FidelityFX SDK 2.4.0)
set "LARP_FSR_PATH=%VODKA_ROOT%\fsr"
set "LARP_UPSCALER=fsr"
set "LARP_SHARPENING=0.5"

rem Sem ray tracing de hardware na arquitetura Pascal: todos os raios falham limpo
set "LARP_RT=off"
set "LARP_RT_MISS=1"
rem 3 shaders de iluminacao indireta RT que geram grao branco em interiores
set "LARP_SKIP_PIPELINES=f22a76fcb967ee59,b58eb3ca6ee46427,f607780aa8e502d0"

rem Diretorios de cache, dados e shaders de substituicao
set "LARP_CACHE_DIR=%VODKA_ROOT%\cache"
set "LARP_DATA_DIR=%VODKA_ROOT%\data"
set "LARP_SHADER_REPLACE=%VODKA_ROOT%\shader-replace"

rem Overlay de performance (F9 alterna)
set "LARP_PERF_OVERLAY=1"

rem Threads de compilacao: 2 durante o jogo (evita crash do driver Pascal), mais no menu inicial
set "LARP_PRELOAD_THREADS=2"
set "LARP_PRELOAD_THREADS_MENU=%GTX10_THREADS_MENU%"
rem Compilacao assincrona de mesh pipelines novos (evita travadas de 1-3s)
set "LARP_ASYNC_MESH=20"
rem Sombras distantes do sol sem mesh (opcional: GTX10_OMBRES=far em config-gtx10.cmd)
if defined GTX10_OMBRES set "LARP_SKIP_SHADOW_MESH=%GTX10_OMBRES%"

if /i "%~1"=="precompile" set "LARP_PRELOAD=1"
if /i "%~1"=="dred" set "LARP_D3D12_DRED=1"

rem Iluminacao indireta substituta (ambient.rs) + exposicao suave (evsoft)
set "LARP_EXPOSURE=%GTX10_EXPOSURE%"
set "LARP_EXPOSURE_SOFT=1"
set "LARP_AMBIENT=0.8"
set "LARP_AMBIENT_ASIDE=1"
set "LARP_AMBIENT_LIVE=%VODKA_ROOT%\ambient-live.txt"
if not exist "%VODKA_ROOT%\ambient-live.txt" copy /y "%VODKA_ROOT%\ambient-live-defaut.txt" "%VODKA_ROOT%\ambient-live.txt" >nul

rem Configuracoes graficas recomendadas para GTX 10 (apenas se ainda nao existir settings.ini)
if not exist "%VODKA_ROOT%\data\7952987A\settings.ini" (
  mkdir "%VODKA_ROOT%\data\7952987A" 2>nul
  copy /y "%VODKA_ROOT%\settings-gtx10.ini" "%VODKA_ROOT%\data\7952987A\settings.ini" >nul
)
if not exist "%VODKA_ROOT%\logs" mkdir "%VODKA_ROOT%\logs"

rem Promove pares mesh vistos nas sessoes anteriores para a via rapida "corner"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%VODKA_ROOT%\meshemu-corner-maj.ps1"

pushd "%VODKA_ROOT%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$log = Join-Path $env:VODKA_ROOT ('logs\vodka-{0:yyyyMMdd-HHmmss}.log' -f (Get-Date)); Write-Host ('Log: ' + $log); & (Join-Path $env:VODKA_ROOT 'vodka-continued.exe') run $env:LARP_GAME_EXE --console $env:GTX10_CONSOLE --execute 2>&1 | ForEach-Object -Begin { $w = New-Object IO.StreamWriter($log, $false, (New-Object Text.UTF8Encoding($false))); $w.AutoFlush = $true } -Process { $s = [string]$_; $w.WriteLine($s); $s } -End { $w.Close() }; exit $LASTEXITCODE"
set "RC=%ERRORLEVEL%"
popd
if not "%RC%"=="0" pause
exit /b %RC%

:configurer
echo.
echo  === Vodka Continued - Pack GTX10 (Pascal): configuracao inicial / first setup ===
echo.
choice /c PE /t 15 /d P /m "Idioma / Language : [P]ortugues, [E]nglish (P em 15s)"
if errorlevel 2 ( set "LANGUE=en" ) else ( set "LANGUE=pt" )
if "%LANGUE%"=="en" (
  set "Q_JEU=Game folder containing game_scarlett_master.exe (drag it here): "
  set "Q_RIEN=No folder given."
  set "Q_PAS=game_scarlett_master.exe not found in"
  set "Q_CLAVIER=Controls: [Q]WERTY, [A]ZERTY, [C]ontroller (Q in 15s)"
  set "Q_FAIT=Setup saved in config-gtx10.cmd (delete it to reconfigure)."
) else (
  set "Q_JEU=Pasta do jogo contendo game_scarlett_master.exe (pode arrastar aqui): "
  set "Q_RIEN=Nenhuma pasta informada."
  set "Q_PAS=game_scarlett_master.exe nao encontrado em"
  set "Q_CLAVIER=Controles: [Q]WERTY, [A]ZERTY, [C]ontrole (Q em 15s)"
  set "Q_FAIT=Configuracao salva em config-gtx10.cmd (apague para reconfigurar)."
)
echo.
set "JEU="
set /p "JEU=%Q_JEU%"
if not defined JEU ( echo %Q_RIEN% & pause & exit /b 1 )
set "JEU=%JEU:"=%"
if "%JEU:~-1%"=="\" set "JEU=%JEU:~0,-1%"
if not exist "%JEU%\game_scarlett_master.exe" ( echo %Q_PAS% "%JEU%" & pause & exit /b 1 )
echo.
choice /c QAC /t 15 /d Q /m "%Q_CLAVIER%"
if errorlevel 3 ( set "CLAVIER=pad" ) else if errorlevel 2 ( set "CLAVIER=azerty" ) else ( set "CLAVIER=qwerty" )
> "%VODKA_ROOT%\config-gtx10.cmd" (
  echo rem Configuracao do Vodka Continued - Pack GTX10 ^(apague este arquivo para reconfigurar^).
  echo set "GTX10_JEU=%JEU%"
  echo set "GTX10_CLAVIER=%CLAVIER%"
  echo set "GTX10_LANGUE=%LANGUE%"
  echo set "GTX10_ADAPTER=GTX 10"
  echo set "GTX10_CONSOLE=series-s"
  echo set "GTX10_DISPLAY_MODE=windowed"
  echo set "GTX10_RESOLUTION=1920x1080"
  echo set "GTX10_EXPOSURE=0.5"
  echo rem 1 = descarta 34 shaders mesh pesados ^(folhas/fogo^); 0 = mantem arvores/folhas ^(recomendado testar na 1080 Ti^).
  echo set "GTX10_SEM_ARVORES=1"
  echo rem Threads de compilacao no primeiro inicio: mude para 2 se o driver travar.
  echo set "GTX10_THREADS_MENU=6"
  echo rem Sombras distantes do sol sem mesh ^(+3%% FPS^): defina far para ativar.
  echo set "GTX10_OMBRES="
)
echo %Q_FAIT%
exit /b 0
