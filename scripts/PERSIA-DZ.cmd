@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul 2>&1
title PERSIA DZ v1.5 - MADE BY VENOM
mode con: cols=86 lines=38

:: === ENABLE ANSI COLORS ===
for /f %%A in ('powershell -NoProfile -InputFormat None -Command "[char]27" ^<nul') do set "E=%%A"
set "RST=%E%[0m"
set "BOLD=%E%[1m"
set "CYN=%E%[96m"
set "MAG=%E%[95m"
set "GLD=%E%[93m"
set "GRN=%E%[92m"
set "RED=%E%[91m"
set "BLU=%E%[94m"
set "WHT=%E%[97m"
set "GRY=%E%[90m"
set "BG_CYN=%E%[46;30m"
set "BG_MAG=%E%[45;97m"
set "BG_GLD=%E%[43;30m"
set "BG_GRN=%E%[42;30m"

set "APP_DIR=%~dp0"
set "CFG_FILE=%APP_DIR%persia_config.cmd"

:: === DEFAULTS ===
set "GPU_VENDOR="
set "GPU_TIER=low"
set "GTA_DIR="
set "SCARLETT_EXE="
set "MFG_UNLOCKER=ON"
set "RES_W=1920"
set "RES_H=1080"
set "RES_NAME=1080p Full HD"
set "UPSCALER=auto"
set "UPSCALER_MODE=auto"
set "FG_MODE=ini"
set "HW_PROFILE=auto"
set "DLSS_PRESET=K"
set "VRS_MODE=0"
set "ASYNC_COMPUTE=1"
set "OVERLAY_MODE=full"
set "DLSS_INT8=off"
set "MOD_MENU=ON"
set "FPS_CAP=ini"
set "REFLEX2_WARP=OFF"
set "DRS_MODE=ON"
set "RT_COMPACT=ON"
set "INLINE_ASYNC=ON"
set "ANISO_CAP=8"
set "CPU_PROFILE=OFF"

if exist "%CFG_FILE%" call "%CFG_FILE%"
if not defined GPU_TIER set "GPU_TIER=low"
if not defined DLSS_PRESET set "DLSS_PRESET=K"
if not defined VRS_MODE set "VRS_MODE=0"
if not defined ASYNC_COMPUTE set "ASYNC_COMPUTE=1"
if not defined OVERLAY_MODE set "OVERLAY_MODE=full"
if not defined DLSS_INT8 set "DLSS_INT8=off"
if not defined MOD_MENU set "MOD_MENU=ON"
if not defined FPS_CAP set "FPS_CAP=ini"
if not defined REFLEX2_WARP set "REFLEX2_WARP=OFF"
if not defined DRS_MODE set "DRS_MODE=ON"
if not defined RT_COMPACT set "RT_COMPACT=ON"
if not defined INLINE_ASYNC set "INLINE_ASYNC=ON"
if not defined ANISO_CAP set "ANISO_CAP=8"
if not defined CPU_PROFILE set "CPU_PROFILE=OFF"

if not defined GPU_VENDOR call :GPU_WIZARD
if not defined GTA_DIR call :CONFIG_GTA
if not defined SCARLETT_EXE call :CONFIG_GTA
if not exist "!SCARLETT_EXE!" call :CONFIG_GTA

:: ========================================================================
:: MAIN MENU (CYAN / GOLD THEME)
:: ========================================================================
:MAIN_MENU
cls
call :PROBE_STATUS
call :BANNER "%CYN%" "%GLD%"
echo   %GRY%+------------------------------------------------------------------------------+%RST%
echo   %GRY%^|%RST%  %WHT%GPU:%RST% %CYN%!GPU_VENDOR!%RST%  %GRY%^|%RST%  %WHT%FG:%RST% %GRN%!FG_MODE!%RST%  %GRY%^|%RST%  %WHT%UNLOCKER:%RST% %GLD%!MFG_UNLOCKER!%RST%  %GRY%^|%RST%  %WHT%PROFILE:%RST% %CYN%!HW_PROFILE!%RST%
echo   %GRY%^|%RST%  %WHT%RES:%RST% %MAG%!RES_W!x!RES_H! (!RES_NAME!)%RST%  %GRY%^|%RST%  %WHT%PROFILE:%RST% %CYN%!HW_PROFILE!%RST%  %GRY%^|%RST%  %WHT%VRS:%RST% %WHT%!VRS_LABEL!%RST%
echo   %GRY%^|%RST%  %WHT%DLL:%RST% SDL3 !SDL3_STAT! ^| DLSS !DLSS_STAT! ^| SL !SL_STAT! ^| MFG !MFG_STAT! ^| FSR !FSR_STAT! ^| XeSS !XESS_STAT!
echo   %GRY%^|%RST%  %WHT%MOD:%RST% Kerosene Alt+F7 / Ghost Alt+F9 !MOD_MENU! !MOD_STAT!  %GRY%^|%RST%  %WHT%PORT:%RST% F7/F9/F10  %GRY%^|%RST%  %WHT%INT8:%RST% %CYN%!DLSS_INT8!%RST%
echo   %GRY%^|%RST%  %WHT%GTA:%RST% %WHT%!GTA_DIR!%RST%
echo   %GRY%+------------------------------------------------------------------------------+%RST%
echo.
echo                       %BG_CYN%  SELECT LAUNCH MODE  %RST%
echo.
echo       %CYN%[ 1 ]%RST%  %BOLD%%WHT%LAUNCH  -  XBOX SERIES S%RST%       %GRY%(Best FPS / 6GB-8GB GPUs)%RST%
echo       %BLU%[ 2 ]%RST%  %BOLD%%WHT%LAUNCH  -  XBOX SERIES X%RST%       %GRY%(Higher Graphics / 8GB+ GPUs)%RST%
echo       %YLW%[ 3 ]%RST%  %BOLD%%WHT%PRESET  -  PERSIA 30 FPS NICE%RST%  %GRY%(1080p Balanced + 2x FG + Zero Stripes)%RST%
echo       %YLW%[ 4 ]%RST%  %BOLD%%WHT%PRESET  -  PERSIA MAX FPS%RST%      %GRY%(1080p Perf 960x544 + 2x FG)%RST%
echo       %GRN%[ 5 ]%RST%  %BOLD%%WHT%LAUNCH  -  NO-MODS BASELINE%RST%    %GRY%(Series S + LARP_NO_MODS=1)%RST%
echo.
echo   %GRY%------------------------------------------------------------------------------%RST%
echo       %CYN%[ P ]%RST%  %BOLD%%CYN%PRE-WARM SHADERS%RST%             %GRY%(Compile full pipeline cache before play)%RST%
echo       %MAG%[ C ]%RST%  %BOLD%%MAG%CONFIGURE%RST%  %GRY%(GTA / Unlocker / Mods / Res 4K / GPU / Runtimes / INI / Cache)%RST%
echo       %RED%[ 0 ]%RST%  %WHT%EXIT%RST%
echo   %GRY%------------------------------------------------------------------------------%RST%
echo.
set "CH="
set /p "CH=  %CYN%PERSIA >%RST% Choose [0-5 / P / C]: "

if "!CH!"=="1" goto LAUNCH_SERIES_S
if "!CH!"=="2" goto LAUNCH_SERIES_X
if "!CH!"=="3" goto LAUNCH_PRESET_NICE
if "!CH!"=="4" goto LAUNCH_PRESET_MAX
if "!CH!"=="5" goto LAUNCH_NO_MODS
if /i "!CH!"=="P" (call :PREWARM_SHADERS & goto MAIN_MENU)
if /i "!CH!"=="C" goto CONFIG_MENU
if "!CH!"=="0" goto END
goto MAIN_MENU

:: ========================================================================
:: CONFIGURE MENU (MAGENTA / CYAN THEME)
:: ========================================================================
:CONFIG_MENU
cls
call :PROBE_STATUS
call :BANNER "%MAG%" "%CYN%"
echo                        %BG_MAG%  CONFIGURE MENU  %RST%
echo.
echo   %MAG%+------------------------------------------------------------------------------+%RST%
echo   %MAG%^|%RST%  %GLD%[ 1 ]%RST%  %BOLD%%WHT%DOSSIER GTA%RST%         : %CYN%!GTA_DIR!%RST%
echo   %MAG%^|%RST%  %GLD%[ 2 ]%RST%  %BOLD%%WHT%MFG UNLOCKER%RST%        : %GRN%!MFG_UNLOCKER!%RST%   %GRY%(Toggle ON / OFF)%RST%
echo   %MAG%^|%RST%  %GLD%[ 3 ]%RST%  %BOLD%%WHT%RESOLUTION (4K)%RST%     : %GLD%!RES_W!x!RES_H!  (!RES_NAME!)%RST%
echo   %MAG%^|%RST%  %GLD%[ 4 ]%RST%  %BOLD%%WHT%CHANGE GPU%RST%          : %CYN%!GPU_VENDOR!%RST%   %GRY%(NVIDIA / AMD / INTEL)%RST%
echo   %MAG%^|%RST%  %GLD%[ 5 ]%RST%  %BOLD%%WHT%RUNTIME OPTIONS%RST%     : %GRN%FG=!FG_MODE! ^| Prof=!HW_PROFILE! ^| INT8=!DLSS_INT8! ^| Mods=!MOD_MENU!%RST%
echo   %MAG%^|%RST%  %GLD%[ 6 ]%RST%  %BOLD%%WHT%SETTINGS.INI EDITOR%RST% : %WHT%Edit graphics keys or open Notepad%RST%
echo   %MAG%^|%RST%  %GLD%[ 7 ]%RST%  %BOLD%%WHT%RUNTIMES ^& HAGS%RST%     : %WHT%Download Core / NVIDIA (DLSS5/INT8/RR) / AMD / Intel%RST%
echo   %MAG%^|%RST%  %GLD%[ 8 ]%RST%  %BOLD%%WHT%CLEAR SHADER CACHE%RST%  : %GRY%(Safe: keeps saves ^& settings.ini)%RST%
echo   %MAG%^|%RST%  %GLD%[ 9 ]%RST%  %BOLD%%WHT%MODS (Alt+F7)%RST%       : %GRN%!MOD_MENU!%RST%   %GRY%(Toggle ON / OFF - Kerosene + ViceHook)%RST%
echo   %MAG%+------------------------------------------------------------------------------+%RST%
echo.
echo       %GRY%[ 0 ]  BACK TO MAIN MENU%RST%
echo.
set "CF="
set /p "CF=  %MAG%CONFIGURE >%RST% Choose [0-9]: "

if "!CF!"=="1" (call :CONFIG_GTA & goto CONFIG_MENU)
if "!CF!"=="2" (
    if /i "!MFG_UNLOCKER!"=="ON" (set "MFG_UNLOCKER=OFF") else (set "MFG_UNLOCKER=ON")
    call :SAVE_CONFIG
    goto CONFIG_MENU
)
if "!CF!"=="3" (call :RES_MENU & goto CONFIG_MENU)
if "!CF!"=="4" (call :GPU_WIZARD & goto CONFIG_MENU)
if "!CF!"=="5" (call :OPTIONS_MENU & goto CONFIG_MENU)
if "!CF!"=="6" (call :SETTINGS_EDITOR & goto CONFIG_MENU)
if "!CF!"=="7" (call :RUNTIMES_MENU & goto CONFIG_MENU)
if "!CF!"=="8" (call :CLEAR_CACHE & goto CONFIG_MENU)
if "!CF!"=="9" (
    if /i "!MOD_MENU!"=="ON" (set "MOD_MENU=OFF") else (set "MOD_MENU=ON")
    call :SAVE_CONFIG
    goto CONFIG_MENU
)
if "!CF!"=="0" goto MAIN_MENU
goto CONFIG_MENU

:: ========================================================================
:: RESOLUTION TABLE MENU (GOLD / GREEN THEME - SUPPORTED SIZES UP TO 4K)
:: ========================================================================
:RES_MENU
cls
call :BANNER "%GLD%" "%GRN%"
echo                      %BG_GLD%  SELECT RESOLUTION (UP TO 4K)  %RST%
echo.
echo   %GLD%+------+------------------+------------------------+-------------------------+%RST%
echo   %GLD%^|%RST% %BOLD%%WHT%NUM%RST%  %GLD%^|%RST% %BOLD%%WHT%RESOLUTION%RST%       %GLD%^|%RST% %BOLD%%WHT%QUALITY%RST%                %GLD%^|%RST% %BOLD%%WHT%RECOMMENDED FOR%RST%         %GLD%^|%RST%
echo   %GLD%+------+------------------+------------------------+-------------------------+%RST%
echo   %GLD%^|%RST% %CYN%[ 1 ]%RST%%GLD%^|%RST% %WHT%1280 x 720%RST%       %GLD%^|%RST% 720p HD (16:9)         %GLD%^|%RST% Ultra Low-End / Max FPS %GLD%^|%RST%
echo   %GLD%^|%RST% %CYN%[ 2 ]%RST%%GLD%^|%RST% %WHT%1280 x 800%RST%       %GLD%^|%RST% 800p (16:10)           %GLD%^|%RST% Handhelds / Budget PC   %GLD%^|%RST%
echo   %GLD%^|%RST% %CYN%[ 3 ]%RST%%GLD%^|%RST% %WHT%1664 x 936%RST%       %GLD%^|%RST% 936p HD+ (16:9)        %GLD%^|%RST% Low-End 4GB-6GB GPUs    %GLD%^|%RST%
echo   %GLD%^|%RST% %GRN%[ 4 ]%RST%%GLD%^|%RST% %GRN%1920 x 1080%RST%      %GLD%^|%RST% %GRN%1080p Full HD (16:9)%RST%   %GLD%^|%RST% %GRN%RTX 3050 6GB (Best)%RST%     %GLD%^|%RST%
echo   %GLD%^|%RST% %CYN%[ 5 ]%RST%%GLD%^|%RST% %WHT%1920 x 1200%RST%      %GLD%^|%RST% 1200p (16:10)          %GLD%^|%RST% 16:10 Laptops/Monitors  %GLD%^|%RST%
echo   %GLD%^|%RST% %MAG%[ 6 ]%RST%%GLD%^|%RST% %WHT%2560 x 1440%RST%      %GLD%^|%RST% 1440p 2K QHD (16:9)    %GLD%^|%RST% Mid / High-End 8GB+     %GLD%^|%RST%
echo   %GLD%^|%RST% %MAG%[ 7 ]%RST%%GLD%^|%RST% %WHT%3440 x 1440%RST%      %GLD%^|%RST% 1440p Ultrawide 21:9   %GLD%^|%RST% High-End Ultrawide      %GLD%^|%RST%
echo   %GLD%^|%RST% %RED%[ 8 ]%RST%%GLD%^|%RST% %BOLD%%GLD%3840 x 2160%RST%      %GLD%^|%RST% %BOLD%%GLD%2160p 4K UHD (16:9)%RST%    %GLD%^|%RST% %GLD%4K Displays / 12GB+%RST%     %GLD%^|%RST%
echo   %GLD%+------+------------------+------------------------+-------------------------+%RST%
echo.
echo       %GRY%[ 0 ]  CANCEL / BACK%RST%
echo.
set "RCH="
set /p "RCH=  %GLD%RESOLUTION >%RST% Choose Number [0-8]: "

if "!RCH!"=="0" exit /b 0
set "RES_OK=0"
if "!RCH!"=="1" (set "RES_W=1280" & set "RES_H=720"  & set "RES_NAME=720p HD"         & set "RES_OK=1")
if "!RCH!"=="2" (set "RES_W=1280" & set "RES_H=800"  & set "RES_NAME=800p 16:10"      & set "RES_OK=1")
if "!RCH!"=="3" (set "RES_W=1664" & set "RES_H=936"  & set "RES_NAME=936p HD+"        & set "RES_OK=1")
if "!RCH!"=="4" (set "RES_W=1920" & set "RES_H=1080" & set "RES_NAME=1080p Full HD"   & set "RES_OK=1")
if "!RCH!"=="5" (set "RES_W=1920" & set "RES_H=1200" & set "RES_NAME=1200p 16:10"     & set "RES_OK=1")
if "!RCH!"=="6" (set "RES_W=2560" & set "RES_H=1440" & set "RES_NAME=1440p 2K QHD"    & set "RES_OK=1")
if "!RCH!"=="7" (set "RES_W=3440" & set "RES_H=1440" & set "RES_NAME=1440p Ultrawide" & set "RES_OK=1")
if "!RCH!"=="8" (set "RES_W=3840" & set "RES_H=2160" & set "RES_NAME=4K UHD"          & set "RES_OK=1")

if "!RES_OK!"=="0" goto RES_MENU

call :SAVE_CONFIG
echo.
echo   %GRN%[OK] Resolution set to !RES_W!x!RES_H! (!RES_NAME!) via LARP_RESOLUTION.%RST%
timeout /t 1 >nul 2>&1
exit /b 0

:: ========================================================================
:: GPU SELECTION WIZARD -> AUTO-FILL RECOMMENDED RUNTIME
:: ========================================================================
:GPU_WIZARD
cls
call :BANNER "%GRN%" "%GLD%"
echo                     %BG_GRN%  STEP 1: SELECT YOUR GPU  %RST%
echo.
echo   %WHT%Choose your Graphics Card to auto-configure the best Runtime:%RST%
echo.
echo       %GRN%[ 1 ]%RST%  %BOLD%%GRN%NVIDIA%RST%   %WHT%(GeForce RTX / GTX)%RST%
echo       %RED%[ 2 ]%RST%  %BOLD%%RED%AMD%RST%      %WHT%(Radeon RX)%RST%
echo       %BLU%[ 3 ]%RST%  %BOLD%%BLU%INTEL%RST%    %WHT%(Arc / Integrated)%RST%
echo.
set "GCH="
set /p "GCH=  %GRN%GPU >%RST% Choose [1-3]: "

if "!GCH!"=="1" goto GPU_NVIDIA
if "!GCH!"=="2" goto GPU_AMD
if "!GCH!"=="3" goto GPU_INTEL
goto GPU_WIZARD

:GPU_NVIDIA
set "GPU_VENDOR=NVIDIA"
set "GPU_TIER=auto"
set "HW_PROFILE=auto"
set "UPSCALER=auto"
set "UPSCALER_MODE=auto"
set "FG_MODE=ini"
set "MFG_UNLOCKER=ON"
set "DLSS_PRESET=K"
set "VRS_MODE=0"
set "ASYNC_COMPUTE=1"
goto GPU_SAVE_AND_CHECK

:GPU_AMD
set "GPU_VENDOR=AMD"
set "GPU_TIER=auto"
set "HW_PROFILE=auto"
set "UPSCALER=auto"
set "UPSCALER_MODE=auto"
set "FG_MODE=ini"
set "MFG_UNLOCKER=OFF"
set "DLSS_PRESET=default"
set "VRS_MODE=0"
set "ASYNC_COMPUTE=1"
goto GPU_SAVE_AND_CHECK

:GPU_INTEL
set "GPU_VENDOR=INTEL"
set "GPU_TIER=auto"
set "HW_PROFILE=auto"
set "UPSCALER=auto"
set "UPSCALER_MODE=auto"
set "FG_MODE=ini"
set "MFG_UNLOCKER=OFF"
set "DLSS_PRESET=default"
set "VRS_MODE=0"
set "ASYNC_COMPUTE=1"

:GPU_SAVE_AND_CHECK
call :SAVE_CONFIG
echo.
echo   %GRN%[OK] GPU set to !GPU_VENDOR! (Profile: auto, FG: from settings.ini / F10).%RST%

call :PROBE_STATUS
set "NEED_DL=0"
if "!SDL3_STAT!"=="[MISSING]" set "NEED_DL=1"
if /i "!GPU_VENDOR!"=="NVIDIA" (
    if "!DLSS_STAT!"=="[MISSING]" set "NEED_DL=1"
    if "!SL_STAT!"=="[MISSING]" set "NEED_DL=1"
    if "!MFG_STAT!"=="[MISSING]" set "NEED_DL=1"
) else if /i "!GPU_VENDOR!"=="INTEL" (
    if "!XESS_STAT!"=="[MISSING]" set "NEED_DL=1"
) else (
    if "!FSR_STAT!"=="[MISSING]" set "NEED_DL=1"
)
if "!NEED_DL!"=="1" (
    echo.
    set "ASK_DL="
    set /p "ASK_DL=  Required !GPU_VENDOR! runtime DLLs are missing. Download ^& verify now? [Y/N]: "
    if /i "!ASK_DL!"=="Y" (
        if /i "!GPU_VENDOR!"=="NVIDIA" (call :DOWNLOAD_PACK NVIDIA_PACK) else if /i "!GPU_VENDOR!"=="INTEL" (call :DOWNLOAD_PACK INTEL_PACK) else (call :DOWNLOAD_PACK AMD_PACK)
    )
)
timeout /t 1 >nul 2>&1
exit /b 0

:: ========================================================================
:: GTA FOLDER & SCARLETT EXE SETUP (DRAG & DROP + ! SAFE)
:: ========================================================================
:CONFIG_GTA
cls
call :BANNER "%MAG%" "%GLD%"
echo                     %BG_MAG%  CONFIGURE GTA FOLDER  %RST%
echo.
echo   %GRY%Tip: You can DRAG ^& DROP your GTA folder directly into this window.%RST%
echo.

:ASK_GTA
setlocal DisableDelayedExpansion
set "IN_DIR="
set /p "IN_DIR=  GTA > Paste or Drop GTA Folder (e.g. C:\GTA): "
if not defined IN_DIR (endlocal & goto ASK_GTA)
set "IN_DIR=%IN_DIR:"=%"
if "%IN_DIR:~-1%"=="\" set "IN_DIR=%IN_DIR:~0,-1%"
if not exist "%IN_DIR%\" (
    echo   [ERR] Folder not found: "%IN_DIR%"
    endlocal
    goto ASK_GTA
)
for /f "delims=" %%A in ("%IN_DIR%") do endlocal & set "GTA_DIR=%%~A"

if exist "!GTA_DIR!\game_scarlett_master.exe" (
    set "SCARLETT_EXE=!GTA_DIR!\game_scarlett_master.exe"
    echo   %GRN%[OK] Auto-detected: !SCARLETT_EXE!%RST%
    goto GTA_DONE
)

:ASK_EXE
setlocal DisableDelayedExpansion
set "IN_EXE="
set /p "IN_EXE=  EXE > Paste or Drop game_scarlett_master.exe: "
if not defined IN_EXE (endlocal & goto ASK_EXE)
set "IN_EXE=%IN_EXE:"=%"
if not exist "%IN_EXE%" (
    echo   [ERR] File not found: "%IN_EXE%"
    endlocal
    goto ASK_EXE
)
for /f "delims=" %%A in ("%IN_EXE%") do endlocal & set "SCARLETT_EXE=%%~A"

:GTA_DONE
call :SAVE_CONFIG
timeout /t 1 >nul 2>&1
exit /b 0

:: ========================================================================
:: RUNTIME OPTIONS SUBMENU
:: ========================================================================
:OPTIONS_MENU
cls
call :PROBE_STATUS
call :BANNER "%MAG%" "%CYN%"
echo                        %BG_MAG%  RUNTIME OPTIONS  %RST%
echo.
echo   %MAG%+------------------------------------------------------------------------------+%RST%
echo   %MAG%^|%RST%  %GLD%[ 1 ]%RST%  %WHT%Frame Generation / MFG%RST% : %GRN%!FG_MODE!%RST%   %GRY%(ini -^> off -^> 2x -^> 3x -^> 4x)%RST%
echo   %MAG%^|%RST%  %GLD%[ 2 ]%RST%  %WHT%MFG Unlocker%RST%           : %GLD%!MFG_UNLOCKER!%RST%
echo   %MAG%^|%RST%  %GLD%[ 3 ]%RST%  %WHT%Hardware Profile%RST%       : %CYN%!HW_PROFILE!%RST%   %GRY%(auto / persia)%RST%
echo   %MAG%^|%RST%  %GLD%[ 4 ]%RST%  %WHT%DLSS Preset%RST%            : %CYN%!DLSS_PRESET!%RST%   %GRY%(K / default)%RST%
echo   %MAG%^|%RST%  %GLD%[ 5 ]%RST%  %WHT%VRS Mode%RST%               : %WHT%!VRS_LABEL!%RST%   %GRY%(OFF recommended for sharp geo)%RST%
echo   %MAG%^|%RST%  %GLD%[ 6 ]%RST%  %WHT%Async Compute%RST%          : %WHT%!ASYNC_LABEL!%RST%
echo   %MAG%^|%RST%  %GLD%[ 7 ]%RST%  %WHT%F9 Perf Overlay%RST%        : %WHT%!OVERLAY_MODE!%RST%   %GRY%(full / simple / off)%RST%
echo   %MAG%^|%RST%  %GLD%[ 8 ]%RST%  %WHT%DLSS INT8 Mode%RST%         : %CYN%!DLSS_INT8!%RST%   %GRY%(off / auto-int8 / auto-perf)%RST%
echo   %MAG%^|%RST%  %GLD%[ 9 ]%RST%  %WHT%Mod Menu (Alt+F7)%RST%      : %GRN%!MOD_MENU!%RST%   %GRY%(ON / OFF; Alt+Arrows/Enter/Back/-)%RST%
echo   %MAG%^|%RST%  %GLD%[ F ]%RST%  %WHT%FPS Cap (Frame Pacer)%RST%  : %CYN%!FPS_CAP!%RST%   %GRY%(ini / off / 30 / 40 / 60)%RST%
echo   %MAG%^|%RST%  %GLD%[ W ]%RST%  %WHT%Reflex 2 Frame Warp%RST%    : %CYN%!REFLEX2_WARP!%RST%   %GRY%(OFF recommended with 2x FG)%RST%
echo   %MAG%^|%RST%  %GLD%[ D ]%RST%  %WHT%DRS (Auto 30/60)%RST%       : %CYN%!DRS_MODE!%RST%   %GRY%(ON = G:-driven 0.50..0.67 scale)%RST%
echo   %MAG%^|%RST%  %GLD%[ R ]%RST%  %WHT%RT Compact (BLAS)%RST%      : %CYN%!RT_COMPACT!%RST%   %GRY%(ON = MINIMIZE_MEMORY static BLAS)%RST%
echo   %MAG%^|%RST%  %GLD%[ A ]%RST%  %WHT%Inline Small Async%RST%     : %CYN%!INLINE_ASYNC!%RST%   %GRY%(ON = cut NVIDIA cross-queue wait)%RST%
echo   %MAG%^|%RST%  %GLD%[ X ]%RST%  %WHT%Aniso Cap (128-bit)%RST%    : %CYN%!ANISO_CAP!x%RST%   %GRY%(8x = 0-loss bandwidth save / 16x)%RST%
echo   %MAG%^|%RST%  %GLD%[ J ]%RST%  %WHT%CPU Profile JSON%RST%       : %CYN%!CPU_PROFILE!%RST%   %GRY%(OFF / ON -^> bench_cpu.json)%RST%
echo   %MAG%+------------------------------------------------------------------------------+%RST%
echo.
echo       %GRY%[ 0 ]  BACK%RST%
echo.
set "OP="
set /p "OP=  %MAG%OPTIONS >%RST% Choose [0-9 / F / W / D / R / A / X / J]: "
if "!OP!"=="0" exit /b 0
if "!OP!"=="1" (
    if /i "!FG_MODE!"=="ini" (set "FG_MODE=off") else if /i "!FG_MODE!"=="off" (set "FG_MODE=2x") else if /i "!FG_MODE!"=="2x" (set "FG_MODE=3x") else if /i "!FG_MODE!"=="3x" (set "FG_MODE=4x") else (set "FG_MODE=ini")
)
if "!OP!"=="2" (if /i "!MFG_UNLOCKER!"=="ON" (set "MFG_UNLOCKER=OFF") else (set "MFG_UNLOCKER=ON"))
if "!OP!"=="3" (if /i "!HW_PROFILE!"=="persia" (set "HW_PROFILE=auto") else (set "HW_PROFILE=persia"))
if "!OP!"=="4" (if /i "!DLSS_PRESET!"=="K" (set "DLSS_PRESET=default") else (set "DLSS_PRESET=K"))
if "!OP!"=="5" (if "!VRS_MODE!"=="1" (set "VRS_MODE=0") else (set "VRS_MODE=1"))
if "!OP!"=="6" (if "!ASYNC_COMPUTE!"=="1" (set "ASYNC_COMPUTE=0") else (set "ASYNC_COMPUTE=1"))
if "!OP!"=="7" (
    if /i "!OVERLAY_MODE!"=="full" (set "OVERLAY_MODE=simple") else if /i "!OVERLAY_MODE!"=="simple" (set "OVERLAY_MODE=off") else (set "OVERLAY_MODE=full")
)
if "!OP!"=="8" (
    if /i "!DLSS_INT8!"=="off" (set "DLSS_INT8=auto-int8") else if /i "!DLSS_INT8!"=="auto-int8" (set "DLSS_INT8=auto-perf") else (set "DLSS_INT8=off")
)
if "!OP!"=="9" (if /i "!MOD_MENU!"=="ON" (set "MOD_MENU=OFF") else (set "MOD_MENU=ON"))
if /i "!OP!"=="F" (
    if /i "!FPS_CAP!"=="ini" (set "FPS_CAP=30") else if "!FPS_CAP!"=="30" (set "FPS_CAP=40") else if "!FPS_CAP!"=="40" (set "FPS_CAP=60") else if "!FPS_CAP!"=="60" (set "FPS_CAP=off") else (set "FPS_CAP=ini")
)
if /i "!OP!"=="W" (if /i "!REFLEX2_WARP!"=="ON" (set "REFLEX2_WARP=OFF") else (set "REFLEX2_WARP=ON"))
if /i "!OP!"=="D" (if /i "!DRS_MODE!"=="ON" (set "DRS_MODE=OFF") else (set "DRS_MODE=ON"))
if /i "!OP!"=="R" (if /i "!RT_COMPACT!"=="ON" (set "RT_COMPACT=OFF") else (set "RT_COMPACT=ON"))
if /i "!OP!"=="A" (if /i "!INLINE_ASYNC!"=="ON" (set "INLINE_ASYNC=OFF") else (set "INLINE_ASYNC=ON"))
if /i "!OP!"=="X" (if "!ANISO_CAP!"=="8" (set "ANISO_CAP=16") else (set "ANISO_CAP=8"))
if /i "!OP!"=="J" (if /i "!CPU_PROFILE!"=="ON" (set "CPU_PROFILE=OFF") else (set "CPU_PROFILE=ON"))
call :SAVE_CONFIG
goto OPTIONS_MENU

:: ========================================================================
:: DIRECT CMD SETTINGS.INI EDITOR + NOTEPAD
:: ========================================================================
:SETTINGS_EDITOR
cls
call :FIND_SETTINGS_INI
call :RUN_PS SHOW_INI "!SETTINGS_INI!"
call :BANNER "%CYN%" "%GLD%"
echo   %WHT%Target:%RST% %GRY%!SETTINGS_INI!%RST%
echo   %CYN%+------------------------------------------------------------------------------+%RST%
echo   %CYN%^|%RST%  %GLD%[ 1 ]%RST%  upscaler            : %WHT%!INI_UPSCALER!%RST%   %GRY%(dlss / fsr / xess / off)%RST%
echo   %CYN%^|%RST%  %GLD%[ 2 ]%RST%  upscaler_mode       : %WHT%!INI_UPSCALER_MODE!%RST%   %GRY%(performance / balanced / quality / native)%RST%
echo   %CYN%^|%RST%  %GLD%[ 3 ]%RST%  frame_generation    : %WHT%!INI_FRAME_GEN!%RST%   %GRY%(off / 2x / 3x / 4x)%RST%
echo   %CYN%^|%RST%  %GLD%[ 4 ]%RST%  frame_generator     : %WHT%!INI_FRAME_GEN_SRC!%RST%   %GRY%(dlss / fsr / xess)%RST%
echo   %CYN%^|%RST%  %GLD%[ 5 ]%RST%  texture_detail      : %WHT%!INI_TEX_DETAIL!%RST%   %GRY%(full / 1 level down / 2 levels down)%RST%
echo   %CYN%^|%RST%  %GLD%[ 6 ]%RST%  draw_scale          : %WHT%!INI_DRAW_SCALE!%RST%   %GRY%(70%% / 80%% / 90%% / 100%%)%RST%
echo   %CYN%^|%RST%  %GLD%[ 7 ]%RST%  vrs_enabled         : %WHT%!INI_VRS!%RST%   %GRY%(off / on)%RST%
echo   %CYN%^|%RST%  %GLD%[ 8 ]%RST%  upscaler_sharpening : %WHT%!INI_SHARP!%RST%   %GRY%(off / 0.1 / 0.2 / 0.3 / 0.5)%RST%
echo   %CYN%^|%RST%  %GLD%[ 9 ]%RST%  neural_rendering    : %WHT%!INI_NR!%RST%   %GRY%(off / on - DLSS 5; RTX + drv 610.88+)%RST%
echo   %CYN%^|%RST%  %GLD%[ A ]%RST%  neural_nr_scale     : %WHT%!INI_NR_SCALE!%RST%   %GRY%(100%% / 75%% / 50%% / 25%%)%RST%
echo   %CYN%^|%RST%  %GLD%[ N ]%RST%  Open settings.ini in Notepad
echo   %CYN%+------------------------------------------------------------------------------+%RST%
echo       %GRY%[ 0 ]  BACK%RST%
echo.
set "ED="
set /p "ED=  %CYN%INI >%RST% Choose [0-9 / A / N]: "
if "!ED!"=="0" exit /b 0
if /i "!ED!"=="N" (
    if exist "!SETTINGS_INI!" (start "" notepad "!SETTINGS_INI!") else (echo   %RED%[WARN] settings.ini not created yet.%RST% & pause)
    goto SETTINGS_EDITOR
)
if "!ED!"=="1" call :EDIT_KEY picture upscaler "dlss / fsr / xess / off"
if "!ED!"=="2" call :EDIT_KEY picture upscaler_mode "performance / balanced / quality / native / ultra quality"
if "!ED!"=="3" call :EDIT_KEY picture frame_generation "off / 2x / 3x / 4x"
if "!ED!"=="4" call :EDIT_KEY picture frame_generator "dlss / fsr / xess"
if "!ED!"=="5" call :EDIT_KEY picture texture_detail "full / 1 level down / 2 levels down"
if "!ED!"=="6" call :EDIT_KEY picture draw_scale "70%% / 80%% / 90%% / 100%%"
if "!ED!"=="7" call :EDIT_KEY untested vrs_enabled "off / on"
if "!ED!"=="8" call :EDIT_KEY picture upscaler_sharpening "off / 0.1 / 0.2 / 0.3 / 0.5 / 0.8 / 1"
if "!ED!"=="9" call :EDIT_KEY picture neural_rendering "off / on"
if /i "!ED!"=="A" call :EDIT_KEY picture neural_rendering_scale "100%% / 75%% / 50%% / 25%%"
goto SETTINGS_EDITOR

:EDIT_KEY
echo.
echo   Choices for [%~1] %~2: %~3
set "EVAL="
set /p "EVAL=  New value (blank=cancel): "
if not defined EVAL exit /b 0
call :RUN_PS SET_INI "!SETTINGS_INI!" "%~1" "%~2=!EVAL!"
timeout /t 1 >nul 2>&1
exit /b 0

:: ========================================================================
:: RUNTIME AUTO-DOWNLOADER & HAGS HEALTH CHECK
:: ========================================================================
:RUNTIMES_MENU
cls
call :PROBE_STATUS
call :BANNER "%GRN%" "%CYN%"
echo                    %BG_GRN%  RUNTIMES AUTO-DOWNLOADER ^& HEALTH  %RST%
echo.
echo   %WHT%Windows HAGS (HwSchMode=2):%RST% !HAGS_STAT!  %GRY%^|%RST%  %WHT%Folder:%RST% %APP_DIR%
echo.
echo   %CYN%[ CORE ]%RST%
echo     - Direct3D 12 Agility SDK 1.620.2                : !D3D12_STAT!
echo     - SDL3 3.4.20                                    : !SDL3_STAT!
echo   %GRN%[ NVIDIA ]%RST%
echo     - NVIDIA DLSS 310.9.16                           : !DLSS_STAT!
echo     - NVIDIA Reflex 2 Frame Warp 310.7               : !LATEWARP_STAT!
echo     - NVIDIA Streamline 2.14.16                      : !SL_STAT!  ^(sl.dlss_g: !SL_DLSSG_STAT!^)
echo     - Universal MFG-Unlocker 1.7.3                   : !MFG_STAT!
echo     - NVIDIA DLSS Ray Reconstruction 310.9.16        : !DLSSRR_STAT!
echo     - DLSS 5 Neural Rendering 310.9.16 (RTX 50)      : !DLSS5_RTX50_STAT!
echo     - DLSS 5 Neural Rendering 310.9.16 (openNR 2/3/4): !DLSS5_OPENNR_STAT!
echo     - DLSS INT8 Accelerator 0.4.3-bugfix2            : !DLSSINT8_STAT!
echo   %RED%[ AMD ]%RST%
echo     - AMD FidelityFX 2.4.0                           : !FSR_STAT!
echo   %BLU%[ INTEL ]%RST%
echo     - Intel XeSS 3.0.2                               : !XESS_STAT!
echo.
echo   %WHT%DOWNLOAD PACKS:%RST%
echo     %CYN%[ 1 ]%RST% Core Pack              %GRY%(D3D12 Agility SDK + SDL3)%RST%
echo     %GRN%[ 2 ]%RST% NVIDIA Essential Pack  %GRY%(Core + DLSS + Reflex 2 + Streamline + MFG)%RST%
echo     %GRN%[ 3 ]%RST% NVIDIA DLSS Ray Recon  %GRY%(nvngx_dlssd.dll 310.9.16)%RST%
echo     %GLD%[ 4 ]%RST% DLSS 5 Neural (RTX 50) %GRY%(NVIDIA-signed ~745 MB -^> dlss\; drv 610.88+)%RST%
echo     %GLD%[ 5 ]%RST% DLSS 5 Neural (20/30/40) %GRY%(openNR ~745 MB -^> dlss-nr-compat\; drv 610.88+)%RST%
echo     %GRN%[ 6 ]%RST% DLSS INT8 Accelerator  %GRY%(RTX 20/30 speedup -> dlss-int8\)%RST%
echo     %RED%[ 7 ]%RST% AMD Pack               %GRY%(Core + FidelityFX 2.4.0)%RST%
echo     %BLU%[ 8 ]%RST% Intel Pack             %GRY%(Core + XeSS 3.0.2)%RST%
echo     %GLD%[ 9 ]%RST% MFG-Unlocker 1.7.3 Only
echo     %MAG%[ A ]%RST% Download ALL Standard  %GRY%(Core + NVIDIA Essential + AMD + Intel)%RST%
echo     %CYN%[ B ]%RST% Open MFG_STREAMLINE_SETUP.md    %GRY%^|%RST%    %GRY%[ 0 ] BACK%RST%
echo.
set "HP="
set /p "HP=  %GRN%RUNTIME >%RST% Choose [0-9 / A / B]: "
if "!HP!"=="0" exit /b 0
if "!HP!"=="1" (call :DOWNLOAD_PACK CORE_PACK & goto RUNTIMES_MENU)
if "!HP!"=="2" (call :DOWNLOAD_PACK NVIDIA_PACK & goto RUNTIMES_MENU)
if "!HP!"=="3" (call :DOWNLOAD_PACK NVIDIA_RR & goto RUNTIMES_MENU)
if "!HP!"=="4" (call :DOWNLOAD_PACK NVIDIA_DLSS5_RTX50 & goto RUNTIMES_MENU)
if "!HP!"=="5" (call :DOWNLOAD_PACK NVIDIA_DLSS5_OPENNR & goto RUNTIMES_MENU)
if "!HP!"=="6" (call :DOWNLOAD_PACK NVIDIA_DLSS_INT8 & goto RUNTIMES_MENU)
if "!HP!"=="7" (call :DOWNLOAD_PACK AMD_PACK & goto RUNTIMES_MENU)
if "!HP!"=="8" (call :DOWNLOAD_PACK INTEL_PACK & goto RUNTIMES_MENU)
if "!HP!"=="9" (call :DOWNLOAD_PACK MFG_ONLY & goto RUNTIMES_MENU)
if /i "!HP!"=="A" (call :DOWNLOAD_PACK ALL_PACK & goto RUNTIMES_MENU)
if /i "!HP!"=="B" (if exist "%APP_DIR%MFG_STREAMLINE_SETUP.md" start "" notepad "%APP_DIR%MFG_STREAMLINE_SETUP.md")
goto RUNTIMES_MENU

:DOWNLOAD_PACK
echo.
echo   Downloading ^& SHA-256 verifying %~1...
call :RUN_PS DOWNLOAD "%~1"
if errorlevel 1 (
    echo   %RED%[WARN] Download/verification failed. Check internet connection.%RST%
) else (
    echo   %GRN%[OK] %~1 installed and SHA-256 verified.%RST%
)
pause
exit /b 0

:: ========================================================================
:: CLEAR SHADER CACHE (SAFE)
:: ========================================================================
:CLEAR_CACHE
cls
call :BANNER "%RED%" "%GLD%"
echo   %WHT%This clears "%LOCALAPPDATA%\larp\cache" (and "%APP_DIR%cache" if present).%RST%
echo   %GRN%Your savegames and settings.ini are NEVER touched.%RST%
echo.
set "CYN_YN="
set /p "CYN_YN=  Clear shader cache now? [Y/N]: "
if /i not "!CYN_YN!"=="Y" exit /b 0
if exist "%LOCALAPPDATA%\larp\cache" (
    rmdir /s /q "%LOCALAPPDATA%\larp\cache" >nul 2>&1
    mkdir "%LOCALAPPDATA%\larp\cache" >nul 2>&1
    echo   %GRN%[OK] Cleared %LOCALAPPDATA%\larp\cache%RST%
)
if exist "%APP_DIR%cache" (
    rmdir /s /q "%APP_DIR%cache" >nul 2>&1
    mkdir "%APP_DIR%cache" >nul 2>&1
    echo   %GRN%[OK] Cleared %APP_DIR%cache%RST%
)
pause
exit /b 0

:: ========================================================================
:: LAUNCH MODES (SERIES S / SERIES X)
:: ========================================================================
:LAUNCH_SERIES_S
set "LAUNCH_CONSOLE=series-s"
set "LAUNCH_LABEL=XBOX SERIES S"
goto DO_LAUNCH

:LAUNCH_SERIES_X
set "LAUNCH_CONSOLE=series-x"
set "LAUNCH_LABEL=XBOX SERIES X"
goto DO_LAUNCH

:LAUNCH_PRESET_NICE
call :APPLY_PRESET "%APP_DIR%presets\persia_nice_30fps_6gb.ini" "PERSIA 30 FPS NICE"
set "LAUNCH_CONSOLE=series-s"
set "LAUNCH_LABEL=PERSIA 30 FPS NICE"
goto DO_LAUNCH

:LAUNCH_PRESET_MAX
call :APPLY_PRESET "%APP_DIR%presets\persia_maxfps_6gb.ini" "PERSIA MAX FPS"
set "LAUNCH_CONSOLE=series-s"
set "LAUNCH_LABEL=PERSIA MAX FPS"
goto DO_LAUNCH

:LAUNCH_NO_MODS
set "MOD_MENU=OFF"
set "LAUNCH_CONSOLE=series-s"
set "LAUNCH_LABEL=NO-MODS BASELINE"
goto DO_LAUNCH

:PREWARM_SHADERS
cls
call :BANNER "%CYN%" "%GLD%"
if not exist "%APP_DIR%persia.exe" (
    echo   %RED%[ERR] persia.exe not found in: %APP_DIR%%RST%
    pause
    exit /b 1
)
if not exist "!SCARLETT_EXE!" (
    echo   %RED%[ERR] game_scarlett_master.exe not found! Re-configuring...%RST%
    call :CONFIG_GTA
)
echo   %CYN%Pre-warming full shader and D3D12 pipeline cache (zero live stutter)...%RST%
echo   %GRY%Target: !GTA_DIR!%RST%
echo.
setlocal DisableDelayedExpansion
set "LARP_GAME_DIR=%GTA_DIR%"
set "LARP_HARDWARE_PROFILE=%HW_PROFILE%"
set "LARP_ASYNC_COMPUTE=%ASYNC_COMPUTE%"
set "LARP_WORKER_STACK_MB=16"
pushd "%APP_DIR%"
"%APP_DIR%persia.exe" prepare-shaders "%GTA_DIR%" --pipelines
set "PW_ERR=%ERRORLEVEL%"
popd
endlocal & set "PW_ERR=%PW_ERR%"
echo.
if "%PW_ERR%"=="0" (
    echo   %GRN%[OK] Shader pipeline cache pre-warmed cleanly!%RST%
) else (
    echo   %RED%[WARN] prepare-shaders exited with code %PW_ERR%.%RST%
)
pause
exit /b 0

:DO_LAUNCH
if not exist "%APP_DIR%persia.exe" (
    echo.
    echo   %RED%[ERR] persia.exe not found in: %APP_DIR%%RST%
    pause
    goto MAIN_MENU
)
if not exist "!SCARLETT_EXE!" (
    echo   %RED%[ERR] game_scarlett_master.exe not found! Re-configuring...%RST%
    call :CONFIG_GTA
)

call :PROBE_STATUS
if "!SDL3_STAT!"=="[MISSING]" (
    cls
    call :BANNER "%RED%" "%GLD%"
    echo   %RED%[ERROR] SDL3.dll is missing next to persia.exe!%RST%
    echo   %WHT%persia.exe cannot start without SDL3.dll.%RST%
    echo.
    set "SDL_DL="
    set /p "SDL_DL=  Download required runtimes now? [Y/N]: "
    if /i "!SDL_DL!"=="Y" (
        if /i "!GPU_VENDOR!"=="NVIDIA" (call :DOWNLOAD_PACK NVIDIA_PACK) else if /i "!GPU_VENDOR!"=="INTEL" (call :DOWNLOAD_PACK INTEL_PACK) else (call :DOWNLOAD_PACK AMD_PACK)
    ) else (
        goto MAIN_MENU
    )
)

set "EFF_FG=!FG_MODE!"
set "EFF_PROF=!HW_PROFILE!"
set "EFF_PRESET=!DLSS_PRESET!"
set "EFF_VRS=!VRS_MODE!"
set "EFF_UNLOCKER=!MFG_UNLOCKER!"

set "TEMP_FG_OFF=0"
if /i not "!EFF_FG!"=="ini" if /i not "!EFF_FG!"=="off" if /i "!GPU_VENDOR!"=="NVIDIA" (
    call :PROBE_STATUS
    if "!SL_STAT!"=="[MISSING]" goto WARN_MISSING_FG
    if /i "!EFF_UNLOCKER!"=="ON" if "!MFG_STAT!"=="[MISSING]" if /i not "!EFF_FG!"=="2x" goto WARN_MISSING_FG
)
goto EXEC_GAME

:WARN_MISSING_FG
cls
call :BANNER "%GLD%" "%RED%"
echo   %GLD%[WARNING] Frame Generation (!EFF_FG!) needs Streamline DLLs in streamline\%RST%
echo   %GLD%and (for RTX 20/30 3x/4x) MFGUnlocker.dll in mfg\.%RST%
echo   %WHT%Status:%RST% DLSS !DLSS_STAT! ^| Streamline !SL_STAT! ^| MFG !MFG_STAT!
echo.
echo       %GRN%[ D ]%RST%  Auto-Download ^& Verify Missing NVIDIA Pack Now
echo       %CYN%[ N ]%RST%  Launch Native Instead (FG=off for this session)
echo       %WHT%[ C ]%RST%  Continue Launching Anyway
echo       %GRY%[ B ]%RST%  Back to Main Menu
echo.
set "FGP="
set /p "FGP=  %GLD%FG >%RST% Select [D/N/C/B]: "
if /i "!FGP!"=="D" (call :DOWNLOAD_PACK NVIDIA_PACK & goto MAIN_MENU)
if /i "!FGP!"=="N" (set "TEMP_FG_OFF=1" & goto EXEC_GAME)
if /i "!FGP!"=="C" goto EXEC_GAME
goto MAIN_MENU

:EXEC_GAME
if "!TEMP_FG_OFF!"=="1" set "EFF_FG=off"
cls
call :BANNER "%CYN%" "%GLD%"
echo   %GRN%==============================================================================%RST%
echo     %BOLD%%WHT%LAUNCHING:%RST% %GLD%!LAUNCH_LABEL!%RST%
echo     %WHT%GPU:%RST% %CYN%!GPU_VENDOR!%RST%  %GRY%^|%RST%  %WHT%RES:%RST% %MAG%!RES_W!x!RES_H!%RST%  %GRY%^|%RST%  %WHT%FG:%RST% %GRN%!EFF_FG!%RST%  %GRY%^|%RST%  %WHT%PROF:%RST% %CYN%!EFF_PROF!%RST%
echo   %GRN%==============================================================================%RST%
echo.

setlocal DisableDelayedExpansion
set "LARP_GAME_DIR=%GTA_DIR%"
set "LARP_RESOLUTION=%RES_W%x%RES_H%"
set "LARP_HARDWARE_PROFILE=%EFF_PROF%"
set "LARP_PERSIA_VRS=%EFF_VRS%"
set "LARP_ASYNC_COMPUTE=%ASYNC_COMPUTE%"
set "LARP_PERF_OVERLAY=%OVERLAY_MODE%"
set "LARP_DLSS_PATH="
set "LARP_STREAMLINE_DIR="
set "LARP_FSR_PATH="
set "LARP_XESS_PATH="
set "LARP_MFG_UNLOCKER="
set "LARP_FRAME_GENERATION="
set "LARP_FRAME_GENERATOR="
set "LARP_DLSS_PRESET="
set "LARP_DLSS_INT8="
set "LARP_DLSS_INT8_FG="
set "LARP_NO_MODS="
set "LARP_FRAME_RATE="
set "LARP_FRAME_WARP_WITH_FG="
set "LARP_PERSIA_DRS="
set "LARP_PERSIA_RT_COMPACT="
set "LARP_PERSIA_INLINE_SMALL_ASYNC="
set "LARP_PERSIA_MAX_ANISO="
set "LARP_CPU_PROFILE="
set "LARP_BENCHMARK_JSON="
set "LARP_WORKER_STACK_MB=16"

if /i "%MOD_MENU%"=="OFF" set "LARP_NO_MODS=1"
if /i not "%FPS_CAP%"=="ini" set "LARP_FRAME_RATE=%FPS_CAP%"
if /i not "%REFLEX2_WARP%"=="ON" set "LARP_FRAME_WARP_WITH_FG=0"
if /i "%DRS_MODE%"=="OFF" set "LARP_PERSIA_DRS=0"
if /i "%RT_COMPACT%"=="OFF" set "LARP_PERSIA_RT_COMPACT=0"
if /i "%INLINE_ASYNC%"=="OFF" set "LARP_PERSIA_INLINE_SMALL_ASYNC=0"
if "%ANISO_CAP%"=="16" set "LARP_PERSIA_MAX_ANISO=16"
if /i "%CPU_PROFILE%"=="ON" (
    set "LARP_CPU_PROFILE=1"
    set "LARP_BENCHMARK_JSON=%APP_DIR%bench_cpu.json"
)

if /i "%GPU_VENDOR%"=="NVIDIA" (
    if /i "%EFF_PRESET%"=="K" set "LARP_DLSS_PRESET=K"
    if exist "%APP_DIR%dlss\nvngx_dlss.dll" set "LARP_DLSS_PATH=%APP_DIR%dlss"
    if exist "%APP_DIR%streamline\sl.interposer.dll" set "LARP_STREAMLINE_DIR=%APP_DIR%streamline"
    if /i "%EFF_UNLOCKER%"=="ON" (
        if exist "%APP_DIR%mfg\MFGUnlocker.dll" (
            set "LARP_MFG_UNLOCKER=%APP_DIR%mfg\MFGUnlocker.dll"
        ) else if exist "%APP_DIR%MFGUnlocker.dll" (
            set "LARP_MFG_UNLOCKER=%APP_DIR%MFGUnlocker.dll"
        )
    )
    if /i not "%DLSS_INT8%"=="off" if exist "%APP_DIR%dlss-int8\dlssg_sm86.dll" (
        set "LARP_DLSS_INT8=%DLSS_INT8%"
        if /i "%EFF_UNLOCKER%"=="ON" set "LARP_DLSS_INT8_FG=0"
    )
)
if exist "%APP_DIR%fsr\amd_fidelityfx_loader_dx12.dll" set "LARP_FSR_PATH=%APP_DIR%fsr"
if exist "%APP_DIR%xess\libxess.dll" set "LARP_XESS_PATH=%APP_DIR%xess"

if /i "%EFF_FG%"=="ini" (
    rem Let settings.ini / F10 control frame_generation and frame_generator
) else if /i "%EFF_FG%"=="off" (
    set "LARP_FRAME_GENERATION=off"
) else (
    set "LARP_FRAME_GENERATION=%EFF_FG%"
)

pushd "%APP_DIR%"
"%APP_DIR%persia.exe" run "%SCARLETT_EXE%" --execute --console %LAUNCH_CONSOLE%
set "EXIT_CODE=%ERRORLEVEL%"
popd
endlocal & set "EXIT_CODE=%EXIT_CODE%"

if not "!EXIT_CODE!"=="0" (
    echo.
    echo   %RED%[WARN] persia.exe exited with code !EXIT_CODE!.%RST%
    pause
)
goto MAIN_MENU

:: ========================================================================
:: CENTERED BIG ASCII BANNER: "PERSIA" + "MADE BY VENOM"
:: ========================================================================
:BANNER
set "B_C1=%~1"
set "B_C2=%~2"
echo.
echo %BOLD%%B_C1%         #######  #######  ######    #####   ###     ###%RST%
echo %BOLD%%B_C1%         ##    ## ##       ##   ##  ##   ##  ###    ## ##%RST%
echo %BOLD%%B_C1%         #######  #####    ######    ####    ###   #######%RST%
echo %BOLD%%B_C1%         ##       ##       ##   ##      ##   ###   ##   ##%RST%
echo %BOLD%%B_C1%         ##       #######  ##    ## #####    ###   ##   ##%RST%
echo.
echo %BOLD%%B_C2%                             MADE BY VENOM%RST%
echo.
exit /b 0

:: ========================================================================
:: HELPERS: SAVE CONFIG / FIND SETTINGS.INI / PROBE STATUS / APPLY PRESET
:: ========================================================================
:SAVE_CONFIG
setlocal DisableDelayedExpansion
(
echo @echo off
echo set "GPU_VENDOR=%GPU_VENDOR%"
echo set "GPU_TIER=%GPU_TIER%"
echo set "GTA_DIR=%GTA_DIR%"
echo set "SCARLETT_EXE=%SCARLETT_EXE%"
echo set "MFG_UNLOCKER=%MFG_UNLOCKER%"
echo set "RES_W=%RES_W%"
echo set "RES_H=%RES_H%"
echo set "RES_NAME=%RES_NAME%"
echo set "UPSCALER=%UPSCALER%"
echo set "UPSCALER_MODE=%UPSCALER_MODE%"
echo set "FG_MODE=%FG_MODE%"
echo set "HW_PROFILE=%HW_PROFILE%"
echo set "DLSS_PRESET=%DLSS_PRESET%"
echo set "VRS_MODE=%VRS_MODE%"
echo set "ASYNC_COMPUTE=%ASYNC_COMPUTE%"
echo set "OVERLAY_MODE=%OVERLAY_MODE%"
echo set "DLSS_INT8=%DLSS_INT8%"
echo set "MOD_MENU=%MOD_MENU%"
echo set "FPS_CAP=%FPS_CAP%"
echo set "REFLEX2_WARP=%REFLEX2_WARP%"
echo set "DRS_MODE=%DRS_MODE%"
echo set "RT_COMPACT=%RT_COMPACT%"
echo set "INLINE_ASYNC=%INLINE_ASYNC%"
echo set "ANISO_CAP=%ANISO_CAP%"
echo set "CPU_PROFILE=%CPU_PROFILE%"
) > "%CFG_FILE%"
endlocal
exit /b 0

:FIND_SETTINGS_INI
set "SETTINGS_INI="
if exist "%APP_DIR%data\settings.ini" (set "SETTINGS_INI=%APP_DIR%data\settings.ini" & exit /b 0)
for /d %%D in ("%APP_DIR%data\*") do (
    if exist "%%~fD\settings.ini" (set "SETTINGS_INI=%%~fD\settings.ini" & exit /b 0)
)
for /d %%D in ("%LOCALAPPDATA%\larp\data\*") do (
    if exist "%%~fD\settings.ini" (set "SETTINGS_INI=%%~fD\settings.ini" & exit /b 0)
)
set "SETTINGS_INI=%LOCALAPPDATA%\larp\data\7952987A\settings.ini"
exit /b 0

:PROBE_STATUS
if "!VRS_MODE!"=="1" (set "VRS_LABEL=ON") else (set "VRS_LABEL=OFF")
if "!ASYNC_COMPUTE!"=="1" (set "ASYNC_LABEL=ON") else (set "ASYNC_LABEL=OFF")
if exist "%APP_DIR%SDL3.dll" (set "SDL3_STAT=[OK]") else (set "SDL3_STAT=[MISSING]")
if exist "%APP_DIR%D3D12\D3D12Core.dll" (set "D3D12_STAT=[OK]") else (set "D3D12_STAT=[MISSING]")
if exist "%APP_DIR%dlss\nvngx_dlss.dll" (set "DLSS_STAT=[OK]") else (set "DLSS_STAT=[MISSING]")
if exist "%APP_DIR%dlss\nvngx_latewarp.dll" (set "LATEWARP_STAT=[OK]") else (set "LATEWARP_STAT=[MISSING]")
if exist "%APP_DIR%dlss\nvngx_dlssd.dll" (set "DLSSRR_STAT=[OK]") else (set "DLSSRR_STAT=[MISSING]")
if exist "%APP_DIR%dlss\nvngx_dlssnr.dll" (set "DLSS5_RTX50_STAT=[OK]") else (set "DLSS5_RTX50_STAT=[MISSING]")
if exist "%APP_DIR%dlss-nr-compat\nvngx_dlssnr.dll" (set "DLSS5_OPENNR_STAT=[OK]") else (set "DLSS5_OPENNR_STAT=[MISSING]")
if exist "%APP_DIR%dlss-int8\dlssg_sm86.dll" (set "DLSSINT8_STAT=[OK]") else (set "DLSSINT8_STAT=[MISSING]")
if exist "%APP_DIR%streamline\sl.interposer.dll" (set "SL_STAT=[OK]") else (set "SL_STAT=[MISSING]")
if exist "%APP_DIR%streamline\sl.dlss_g.dll" (set "SL_DLSSG_STAT=[OK]") else (set "SL_DLSSG_STAT=[MISSING]")
if exist "%APP_DIR%mfg\MFGUnlocker.dll" (set "MFG_STAT=[OK]") else if exist "%APP_DIR%MFGUnlocker.dll" (set "MFG_STAT=[OK]") else (set "MFG_STAT=[MISSING]")
if exist "%APP_DIR%fsr\amd_fidelityfx_loader_dx12.dll" (set "FSR_STAT=[OK]") else (set "FSR_STAT=[MISSING]")
if exist "%APP_DIR%xess\libxess.dll" (set "XESS_STAT=[OK]") else (set "XESS_STAT=[MISSING]")
if exist "%APP_DIR%mods\Kerosene.asi" if exist "%APP_DIR%mods\ViceHook.dll" (set "MOD_STAT=[OK]") else (set "MOD_STAT=[MISSING]")
if not defined MOD_STAT set "MOD_STAT=[MISSING]"
set "HAGS_STAT=[WARN] Disabled"
for /f "tokens=3" %%A in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" /v HwSchMode ^<nul 2^>nul') do (
    if /i "%%A"=="0x2" set "HAGS_STAT=[OK] Enabled"
    if "%%A"=="2" set "HAGS_STAT=[OK] Enabled"
)
exit /b 0

:RUN_PS
setlocal DisableDelayedExpansion
set "PERSIA_SCRIPT=%~f0"
set "PERSIA_ROOT=%APP_DIR%"
set "PERSIA_ACTION=%~1"
set "PERSIA_ARG1=%~2"
set "PERSIA_ARG2=%~3"
set "PERSIA_ARG3=%~4"
if /i "%PERSIA_ACTION%"=="SHOW_INI" (
    for /f "usebackq tokens=1,* delims==" %%A in (`powershell -NoProfile -InputFormat None -ExecutionPolicy Bypass -Command "$c=[IO.File]::ReadAllText($env:PERSIA_SCRIPT);$i=$c.LastIndexOf('###PERSIA_PS_START');& ([scriptblock]::Create($c.Substring($i)))" ^<nul`) do (
        set "%%A=%%B"
    )
    endlocal & (
        set "INI_UPSCALER=%INI_UPSCALER%"
        set "INI_UPSCALER_MODE=%INI_UPSCALER_MODE%"
        set "INI_FRAME_GEN=%INI_FRAME_GEN%"
        set "INI_FRAME_GEN_SRC=%INI_FRAME_GEN_SRC%"
        set "INI_TEX_DETAIL=%INI_TEX_DETAIL%"
        set "INI_DRAW_SCALE=%INI_DRAW_SCALE%"
        set "INI_VRS=%INI_VRS%"
        set "INI_SHARP=%INI_SHARP%"
        set "INI_NR=%INI_NR%"
        set "INI_NR_SCALE=%INI_NR_SCALE%"
    )
    exit /b 0
)
powershell -NoProfile -InputFormat None -ExecutionPolicy Bypass -Command "$c=[IO.File]::ReadAllText($env:PERSIA_SCRIPT);$i=$c.LastIndexOf('###PERSIA_PS_START');if($i -lt 0){exit 1};& ([scriptblock]::Create($c.Substring($i)))" <nul
set "PS_ERR=%ERRORLEVEL%"
endlocal & exit /b %PS_ERR%

:END
cls
echo %CYN%  Goodbye from PERSIA DZ - MADE BY VENOM%RST%
endlocal
exit /b 0

###PERSIA_PS_START
$ErrorActionPreference = 'Stop'
$action = $env:PERSIA_ACTION
$root   = $env:PERSIA_ROOT
$arg1   = $env:PERSIA_ARG1
$arg2   = $env:PERSIA_ARG2
$arg3   = $env:PERSIA_ARG3

function Read-IniLines([string]$path) {
    $list = [System.Collections.Generic.List[string]]::new()
    if (Test-Path -LiteralPath $path) {
        foreach ($line in [IO.File]::ReadAllLines($path, [Text.UTF8Encoding]::new($false))) { $list.Add($line) }
    } else {
        foreach ($line in @('; PERSIA DZ v1.5 settings.ini', '', '[picture]', '', '[untested]', '')) { $list.Add($line) }
    }
    return ,$list
}

function Set-IniValue([System.Collections.Generic.List[string]]$lines, [string]$section, [string]$key, [string]$val) {
    $secHeader = "[$section]"
    $secIdx = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i].Trim().ToLowerInvariant() -eq $secHeader.ToLowerInvariant()) { $secIdx = $i; break }
    }
    if ($secIdx -lt 0) { $lines.Add(''); $lines.Add($secHeader); $secIdx = $lines.Count - 1 }
    $secEnd = $lines.Count
    for ($i = $secIdx + 1; $i -lt $lines.Count; $i++) {
        $t = $lines[$i].Trim()
        if ($t.StartsWith('[') -and $t.EndsWith(']')) { $secEnd = $i; break }
    }
    for ($i = $secIdx + 1; $i -lt $secEnd; $i++) {
        $t = $lines[$i].Trim()
        if ($t.StartsWith(';') -or $t.StartsWith('#') -or [string]::IsNullOrWhiteSpace($t)) { continue }
        $eq = $t.IndexOf('=')
        if ($eq -gt 0 -and $t.Substring(0, $eq).Trim().ToLowerInvariant() -eq $key.ToLowerInvariant()) {
            $lines[$i] = "$key = $val"
            return
        }
    }
    $lines.Insert($secEnd, "$key = $val")
}

function Get-IniMap([string]$path) {
    $map = @{}
    if (-not (Test-Path -LiteralPath $path)) { return $map }
    foreach ($line in (Get-Content -LiteralPath $path -Encoding UTF8)) {
        $t = $line.Trim()
        if ([string]::IsNullOrWhiteSpace($t) -or $t.StartsWith(';') -or $t.StartsWith('#') -or ($t.StartsWith('[') -and $t.EndsWith(']'))) { continue }
        $eq = $t.IndexOf('=')
        if ($eq -gt 0) { $map[$t.Substring(0, $eq).Trim().ToLowerInvariant()] = $t.Substring($eq + 1).Trim() }
    }
    return $map
}

function Save-IniWithBackup([string]$path, [System.Collections.Generic.List[string]]$lines) {
    $dir = Split-Path -Parent $path
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    if (Test-Path -LiteralPath $path) { Copy-Item -LiteralPath $path -Destination ($path + '.bak') -Force }
    [IO.File]::WriteAllLines($path, $lines, [Text.UTF8Encoding]::new($false))
}

if ($action -eq 'SHOW_INI') {
    $m = Get-IniMap $arg1
    $g = { param($k, $d) if ($m.ContainsKey($k)) { $m[$k] } else { $d } }
    Write-Output ('INI_UPSCALER=' + (& $g 'upscaler' 'default'))
    Write-Output ('INI_UPSCALER_MODE=' + (& $g 'upscaler_mode' 'default'))
    Write-Output ('INI_FRAME_GEN=' + (& $g 'frame_generation' 'default'))
    Write-Output ('INI_FRAME_GEN_SRC=' + (& $g 'frame_generator' 'default'))
    Write-Output ('INI_TEX_DETAIL=' + (& $g 'texture_detail' 'default'))
    Write-Output ('INI_DRAW_SCALE=' + (& $g 'draw_scale' 'default'))
    Write-Output ('INI_VRS=' + (& $g 'vrs_enabled' 'default'))
    Write-Output ('INI_SHARP=' + (& $g 'upscaler_sharpening' 'default'))
    Write-Output ('INI_NR=' + (& $g 'neural_rendering' 'default'))
    Write-Output ('INI_NR_SCALE=' + (& $g 'neural_rendering_scale' 'default'))
    exit 0
}

if ($action -eq 'SET_INI') {
    $kv = $arg3.Split('=', 2)
    $lines = Read-IniLines $arg1
    Set-IniValue $lines $arg2 $kv[0].Trim() $kv[1].Trim()
    Save-IniWithBackup $arg1 $lines
    Write-Output "[OK] Updated [$arg2] $($kv[0].Trim()) = $($kv[1].Trim()) (backup: $arg1.bak)"
    exit 0
}

if ($action -eq 'APPLY_GPU') {
    $parts = $arg2.Split('|')
    $vendor = $parts[0]; $upscaler = $parts[1]; $mode = $parts[2]; $fg = $parts[3]
    $lines = Read-IniLines $arg1
    Set-IniValue $lines 'picture' 'display_mode' 'borderless'
    Set-IniValue $lines 'picture' 'upscaler' $upscaler
    Set-IniValue $lines 'picture' 'upscaler_mode' $mode
    Set-IniValue $lines 'picture' 'upscaler_sharpening' '0.2'
    Set-IniValue $lines 'picture' 'upscaler_sharpener' 'rcas'
    Set-IniValue $lines 'picture' 'texture_detail' 'full'
    Set-IniValue $lines 'picture' 'frame_generation' $fg
    Set-IniValue $lines 'picture' 'frame_generator' $(if ($vendor -eq 'NVIDIA') { 'dlss' } else { 'fsr' })
    Set-IniValue $lines 'picture' 'reflex' $(if ($vendor -eq 'NVIDIA') { 'on' } else { 'off' })
    Set-IniValue $lines 'picture' 'draw_scale' '80%'
    Set-IniValue $lines 'picture' 'crowd_density' '50%'
    Set-IniValue $lines 'picture' 'traffic_density' '50%'
    Set-IniValue $lines 'picture' 'motion_blur' 'off'
    Set-IniValue $lines 'untested' 'vrs_enabled' 'off'
    Set-IniValue $lines 'untested' 'directional_shadow_quality' 'low'
    Set-IniValue $lines 'untested' 'local_shadow_quality' 'low'
    Set-IniValue $lines 'untested' 'volumetrics_quality' 'low'
    Set-IniValue $lines 'untested' 'reflection_quality' 'low'
    Set-IniValue $lines 'untested' 'bvh_quality' 'low'
    Set-IniValue $lines 'untested' 'rt_directional_shadows' 'low'
    Set-IniValue $lines 'untested' 'rt_local_shadows' 'low'
    Set-IniValue $lines 'untested' 'rt_lod_light_shadows' 'off'
    Set-IniValue $lines 'untested' 'rt_dynamic_shadows' 'off'
    Set-IniValue $lines 'untested' 'async_compute_enabled' 'on'
    Save-IniWithBackup $arg1 $lines
    Write-Output "[OK] Wrote recommended $vendor settings to $arg1 (backup: $arg1.bak)"
    exit 0
}

if ($action -eq 'DOWNLOAD') {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $curl = Get-Command curl.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    function Get-Sha256([string]$p) {
        $sha = [Security.Cryptography.SHA256]::Create()
        $s = [IO.File]::OpenRead($p)
        try { return [BitConverter]::ToString($sha.ComputeHash($s)).Replace('-', '') } finally { $s.Dispose(); $sha.Dispose() }
    }
    function Fetch-Url([string]$url, [string]$dest) {
        if ($curl) {
            & $curl.Source --location --fail --silent --show-error --retry 2 --proto '=https' --proto-redir '=https' --output $dest $url
            if ($LASTEXITCODE -ne 0) { throw "Download failed: $url" }
        } else {
            Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
        }
    }
    $dlssBase = 'https://github.com/NVIDIA/DLSS/raw/9981c6350dc58c0ce21f024fd65e31e851c31689'
    $fsrBase  = 'https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/raw/7539ae8b6568ad29ed78a753404351daf3b5cca7/Kits/FidelityFX'
    function New-PackFile([string]$n, [string]$s, [string]$src) {
        return [pscustomobject]@{ Name = $n; Sha = $s; Src = $src }
    }
    $packs = @{
        D3D12 = @{
            Folder = 'D3D12'; Archive = 'https://api.nuget.org/v3-flatcontainer/microsoft.direct3d.d3d12/1.620.2/microsoft.direct3d.d3d12.1.620.2.nupkg'
            ArcSha = '70489669C2BBEAF318B62D72B0AC3E753D521387BFC848C9763791C4E920BFCC'
            Files = @(
                (New-PackFile 'D3D12Core.dll' '70A6D47D335B4A15180544C01A35B84474522A369DC582D85FE057313A3AEAA0' 'build/native/bin/x64/D3D12Core.dll'),
                (New-PackFile 'LICENSE.txt' 'C30B054818F141F016901BBB6260069BED3BDB0EE30BBAD52F389258EC1A50AF' 'LICENSE.txt')
            )
        }
        DLSS = @{
            Folder = 'dlss'; Base = $dlssBase
            Files = @(
                (New-PackFile 'nvngx_dlss.dll' 'D00B5B0AB29C3CA101B70C3A5ECB3A01B7EF33766A3383A28A18623083E6123E' 'lib/Windows_x86_64/rel/nvngx_dlss.dll'),
                (New-PackFile 'LICENSE.txt' 'D4216E39EBEF5F9B50A6712EBB37BEEB5379862A67733A9999C651F21592AAF0' 'LICENSE.txt')
            )
        }
        DLSSLATEWARP = @{
            Folder = 'dlss'; Base = 'https://github.com/skuza-oss/vodka-runtimes/releases/download/latewarp-310.7'
            Files = @(
                (New-PackFile 'nvngx_latewarp.dll' '4CD075C1602458F731480DB39C8C84965FB15C36E77C5ECC3304A6C199A893D2' 'nvngx_latewarp.dll')
            )
        }
        DLSSRR = @{
            Folder = 'dlss'; Base = $dlssBase
            Files = @(
                (New-PackFile 'nvngx_dlssd.dll' 'B49435AE346F227FEAFE7BBE937D88277EA0EE7323975EC06488F377FDB46CEE' 'lib/Windows_x86_64/rel/nvngx_dlssd.dll')
            )
        }
        DLSS5_RTX50 = @{
            Folder = 'dlss'; Archive = 'https://github.com/ShyVortex/dlss-unlocked/releases/download/NR-v0.10.11/dlss-unlocked-standalone-NR-v0.10.11.zip'
            ArcSha = 'CCDAEED76F8A1CF4247909B11635B79AA23A727012A7BAF867C8B4796F7488E4'
            Files = @(
                (New-PackFile 'nvngx_dlssnr.dll' '2BC19BC09A7B89DD44F73E2AC0108FCC586E2154BDD0830F242F4F040E28789F' 'OptiScaler/streamline/nvngx_dlssnr.dll')
            )
        }
        DLSS5_OPENNR = @{
            Folder = 'dlss-nr-compat'; Archive = 'https://github.com/ShyVortex/dlss-unlocked/releases/download/NR-v0.10.11/dlss-unlocked-standalone-NR-v0.10.11.zip'
            ArcSha = 'CCDAEED76F8A1CF4247909B11635B79AA23A727012A7BAF867C8B4796F7488E4'
            Files = @(
                (New-PackFile 'nvngx_dlssnr.dll' 'CDFA6C1EC784867182164C7836F324F087B5C9F374D0C9FE46F54999FEABF3ED' 'nvngx_dlssnr.dll')
            )
        }
        DLSSINT8 = @{
            Folder = 'dlss-int8'; Archive = 'https://github.com/sdli1995/dlssg_for_sm86/releases/download/0.4.3-bugfix2/dlssg-release-0.4.3-bugfix2-x64.zip'
            ArcSha = '032735C063D372D52961CA4583D449FA2F800BE74D5D6373DA3EE9B574BC0860'
            Files = @(
                (New-PackFile 'dlssg_sm86.dll' '898190FE1521027CD6B3A2A881A2558A993BE7DBF9C94EC90C6128E36F634A56' 'version.dll'),
                (New-PackFile 'dlssg_sm86/backend/sm86_backend.dll' '2E73FF16DB16CF75BD9AECFDBE918520C112DB4595572602BAB0BE311E472FDB' 'dlssg_sm86/backend/sm86_backend.dll'),
                (New-PackFile 'dlssg_sm86/kernels/fg_kernels.dll' '1B98A185873EDEFBFAC0FBC2874B1DA85289B84C963D340F87C7CC5E7EAFF7B3' 'dlssg_sm86/kernels/fg_kernels.dll'),
                (New-PackFile 'dlssg_sm86/runtime/nvngx_dlssg.dll' 'CADEE1AA6DB3907BABDC3285DA2AEBC4553D92B89C38BA3EAE8ABD8BBA1BEA72' 'dlssg_sm86/runtime/nvngx_dlssg.dll'),
                (New-PackFile 'dlssg_sm86/sr/nvngx_dlss.dll' '858CCFF96360C3098DB9264CD6F13D04A027E09B6CE7AD5BBC297570E824B4F2' 'dlssg_sm86/sr/nvngx_dlss.dll'),
                (New-PackFile 'dlssg_sm86/sr/sr_kernels.dll' 'DA77FB2EE39137145545511B68A179C85942B32615DDC615DCC4807A9C48801C' 'dlssg_sm86/sr/sr_kernels.dll'),
                (New-PackFile 'dlssg_sm86/rr/nvngx_dlssd.dll' '8BE37E0DA7A04852A84E45315F7D231CA59A3C3C71F6B4EA9680E883966B3CBF' 'dlssg_sm86/rr/nvngx_dlssd.dll'),
                (New-PackFile 'dlssg_sm86/rr/rr_kernels.dll' '66450C1E516C8341323ADB95EB4B872B8165EE6BEC0EDC0C7919368C94D4CC7A' 'dlssg_sm86/rr/rr_kernels.dll'),
                (New-PackFile 'THIRD_PARTY_NOTICES.txt' '4963071AAD4988B4B2323A35EB36AE0FBB23FABA3D50BE03CF0D85313F5206B9' 'THIRD_PARTY_NOTICES.txt')
            )
        }
        Streamline = @{
            Folder = 'streamline'; Archive = 'https://github.com/NVIDIA-RTX/Streamline/releases/download/v2.14.16/streamline-sdk-v2.14.16.zip'
            ArcSha = '32041E51DB0CAB709A271B72A352281B690C2ABBD669A827809401A5DD23956B'
            Files = @(
                (New-PackFile 'sl.interposer.dll' 'B1D7395AEBD7B9722841D64DCF7433680020B6A8E421F851C16D5BA0C2182EDF' 'bin/x64/sl.interposer.dll'),
                (New-PackFile 'sl.common.dll' '38EEA3B4209AFC455636EA372B5933D65FCC13BECEC6C84D101DCFC4D8648F75' 'bin/x64/sl.common.dll'),
                (New-PackFile 'sl.dlss_g.dll' '3ED9538DF724993BEA8A050195A6A78B9C8C8A566D5B05ADE477AAB3C390E90F' 'bin/x64/sl.dlss_g.dll'),
                (New-PackFile 'sl.reflex.dll' '443577E869352436FF7EC8F4D9C90418D3E95368436CE219261E0F4F07A38122' 'bin/x64/sl.reflex.dll'),
                (New-PackFile 'sl.pcl.dll' '5698C38E722318681F215C9FE68E45B9BEDD51378ACC699D8EEE26E961E57770' 'bin/x64/sl.pcl.dll'),
                (New-PackFile 'nvngx_dlssg.dll' '8D59D49B36410DD6B62FEF2503A5871D347415BD85D943FA0848563A95DD50C7' 'bin/x64/nvngx_dlssg.dll'),
                (New-PackFile 'license.txt' '7B6F23E7D6F3AD6292F9308D2B42CDC3D82AE4E9B2ABB55F230279D83BEDD43D' 'license.txt')
            )
        }
        MFG = @{
            Folder = 'mfg'; Archive = 'https://github.com/dashdogy/MFG-Unlocker/releases/download/v1.7.3/MFGUnlocker-v1.7.3.zip'
            ArcSha = '004A22747FD00AA0EA906B5D9A6F2F7EF35578631B7F3849DA73CBA811CD1222'
            Files = @(
                (New-PackFile 'MFGUnlocker.dll' 'AE31D1D40AD47C017E7A61C94B40EE828475EBC544BF4A84711C70B7FA46DB7C' 'MFGUnlocker.dll')
            )
        }
        FSR = @{
            Folder = 'fsr'; Base = $fsrBase
            Files = @(
                (New-PackFile 'amd_fidelityfx_loader_dx12.dll' 'E2191D3C0828BE45EB8AFFD4E3EC0378F2293ADC345B772A7170EDCF3B021ECB' 'signedbin/amd_fidelityfx_loader_dx12.dll'),
                (New-PackFile 'amd_fidelityfx_upscaler_dx12.dll' 'AAD4FCCCCB29084A655F9A4F9F613BD22C8C03FB4A0F8840148CC6543B4CCACE' 'signedbin/amd_fidelityfx_upscaler_dx12.dll'),
                (New-PackFile 'amd_fidelityfx_framegeneration_dx12.dll' 'E6843252F58B0341A0D80F6A20BC0D840643EE95BC48C22CAC08745344577BB6' 'signedbin/amd_fidelityfx_framegeneration_dx12.dll'),
                (New-PackFile 'LICENSE.md' '32357259B965D6A8001E9E508BA60EDA6034027C5923A7D226FFBAFF813C2BFB' 'docs/license.md')
            )
        }
        SDL3 = @{
            Folder = ''; Archive = 'https://github.com/libsdl-org/SDL/releases/download/release-3.4.20/SDL3-3.4.20-win32-x64.zip'
            ArcSha = '368BED8B24E44AD9EA372990814F2343FCFB9E468ABB7F8F4A3BC146C7304752'
            Files = @(
                (New-PackFile 'SDL3.dll' '66844F10251CC1C10619ED5D8E4E3224F564900EE6D69BA87D63DE782ADDAE40' 'SDL3.dll')
            )
        }
        XESS = @{
            Folder = 'xess'; Archive = 'https://github.com/intel/xess/releases/download/v3.0.2/XeSS_SDK_3.0.2.zip'
            ArcSha = '88B8A373F30E33F3558A77A93E634F11B8132FC3047EA1A8EDEEAD32B8471990'
            Files = @(
                (New-PackFile 'libxess.dll' '251659DD84A3E84DE67C886A4186E01F3ECA49B00641906FE38BB6B807E5D5B7' 'bin/libxess.dll'),
                (New-PackFile 'libxess_fg.dll' 'EC5E0C65E075570C6EDE72618BB666D0BE0C2E10B2EA9762C0FE8CB8E375AB27' 'bin/libxess_fg.dll'),
                (New-PackFile 'libxell.dll' 'D2030DCD694FDA8F2EC7E044B13E6DB8F0B56D4BA9113A5EFAD334E3F3DED8C7' 'bin/libxell.dll'),
                (New-PackFile 'LICENSE.txt' '784BE42C39A4A4D03CF85D88E15E59D75828FCA773CE45B8DBFFFBD7EAF208DF' 'LICENSE.txt')
            )
        }
    }
    $sel = switch ($arg1) {
        'CORE_PACK'           { @('D3D12','SDL3') }
        'NVIDIA_PACK'         { @('D3D12','DLSS','DLSSLATEWARP','Streamline','MFG','SDL3') }
        'NVIDIA_RR'           { @('DLSSRR') }
        'NVIDIA_DLSS5_RTX50'  { @('DLSS5_RTX50') }
        'NVIDIA_DLSS5_OPENNR' { @('DLSS5_OPENNR') }
        'NVIDIA_DLSS_INT8'    { @('DLSSINT8') }
        'AMD_PACK'            { @('D3D12','FSR','SDL3') }
        'INTEL_PACK'          { @('D3D12','XESS','SDL3') }
        'MFG_ONLY'            { @('MFG') }
        'ALL_PACK'            { @('D3D12','DLSS','DLSSLATEWARP','Streamline','MFG','FSR','XESS','SDL3') }
        default               { throw "Unknown runtime pack: $arg1" }
    }
    foreach ($name in $sel) {
        $p = $packs[$name]
        $destDir = if ($p.Folder) { Join-Path $root $p.Folder } else { $root }
        if (-not (Test-Path -LiteralPath $destDir)) { New-Item -ItemType Directory -Path $destDir -Force | Out-Null }
        $need = @($p.Files | Where-Object {
            $dst = Join-Path $destDir $_.Name
            -not ((Test-Path -LiteralPath $dst) -and ((Get-Sha256 $dst) -eq $_.Sha))
        })
        if ($need.Count -eq 0) { Write-Host "[OK] $name already verified in $destDir"; continue }
        $stage = Join-Path ([IO.Path]::GetTempPath()) ('persia-dl-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $stage -Force | Out-Null
        $zip = $null
        try {
            Write-Host "Downloading $name..."
            if ($p.Archive) {
                $arcPath = Join-Path $stage 'pkg.zip'
                Fetch-Url $p.Archive $arcPath
                $actualArc = Get-Sha256 $arcPath
                if ($actualArc -ne $p.ArcSha) { throw "$name archive SHA-256 mismatch ($actualArc vs $($p.ArcSha))" }
                $zip = [IO.Compression.ZipFile]::OpenRead($arcPath)
            }
            foreach ($f in $need) {
                $staged = Join-Path $stage ([IO.Path]::GetFileName($f.Name))
                if ($zip) {
                    $entry = $zip.GetEntry($f.Src)
                    if (-not $entry) { throw "$name archive missing $($f.Src)" }
                    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $staged, $true)
                } else {
                    Fetch-Url ($p.Base + '/' + $f.Src) $staged
                }
                $actualFile = Get-Sha256 $staged
                if ($actualFile -ne $f.Sha) { throw "$name file $($f.Name) SHA-256 mismatch ($actualFile vs $($f.Sha))" }
                $dstFile = Join-Path $destDir $f.Name
                $dstParent = Split-Path -Parent $dstFile
                if (-not (Test-Path -LiteralPath $dstParent)) { New-Item -ItemType Directory -Path $dstParent -Force | Out-Null }
                Copy-Item -LiteralPath $staged -Destination $dstFile -Force
                Write-Host "  Installed $($f.Name) (SHA-256 verified)"
            }
        } finally {
            if ($zip) { $zip.Dispose() }
            Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    exit 0
}
