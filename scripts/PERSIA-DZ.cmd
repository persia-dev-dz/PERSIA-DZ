@echo off
setlocal EnableExtensions DisableDelayedExpansion
title PERSIA DZ v1.0 - Fork of VODKA for Low-End PCs
chcp 65001 >nul 2>&1

set "ROOT=%~dp0"
set "CFG_FILE=%ROOT%persia_config.cmd"
set "PERSIA_EXE=%ROOT%persia.exe"

if not exist "%PERSIA_EXE%" (
    echo [ERROR] persia.exe not found next to PERSIA-DZ.cmd:
    echo   "%PERSIA_EXE%"
    echo.
    pause
    exit /b 1
)

call :load_defaults
if exist "%CFG_FILE%" call "%CFG_FILE%"

if not defined GPU_VENDOR call :wizard_gpu
if not defined GTA_DIR call :wizard_paths
if not exist "%SCARLETT_EXE%" call :wizard_paths

:main_menu
cls
call :probe_status
echo ============================================================================
echo   PERSIA DZ v1.0   ^(Fork of VODKA for Low-End PCs - GPL-3.0^)
echo ============================================================================
echo   GPU / Mode   : %GPU_VENDOR% ^(%GPU_TIER%^)  ^|  Preferred Console: %CONSOLE_DEFAULT%
echo   GTA Folder   : %GTA_DIR%
echo   Title EXE    : %SCARLETT_EXE%
echo ----------------------------------------------------------------------------
echo   Profile      : %HW_PROFILE%      DLSS Preset : %DLSS_PRESET%      VRS : %VRS_LABEL%
echo   FG / MFG     : %FG_MODE%          MFG Unlocker: %MFG_UNLOCKER%    Async: %ASYNC_LABEL%    Overlay: %OVERLAY_MODE%
echo ----------------------------------------------------------------------------
echo   Runtimes     : DLSS %DLSS_STAT% ^| SL %SL_STAT% ^| MFG %MFG_STAT% ^| FSR %FSR_STAT% ^| HAGS %HAGS_STAT%
echo ============================================================================
echo.
echo   [1] Launch Game - Xbox Series S Mode   ^(Recommended for 6GB / Low-End PCs^)
echo   [2] Launch Game - Xbox Series X Mode   ^(Higher fidelity / 8GB+ GPUs^)
echo   [3] Configure GTA Folder ^& game_scarlett_master.exe Path
echo   [4] Apply Preset ^(RTX 3050 6GB [MFG x3] / Native^) or Re-Run GPU Wizard
echo   [5] Edit settings.ini                  ^(Direct CMD Editor or Notepad^)
echo   [6] Customize Runtime Options          ^(FG/MFG, Unlocker, Profile, VRS, Overlay^)
echo   [7] Runtime Auto-Downloader ^& Health Check ^(DLSS, Streamline, MFG, FSR, HAGS^)
echo   [8] Clear Shader Cache                 ^(Keeps saves ^& settings.ini safe^)
echo   [0] Exit
echo.
set "PICK="
set /p "PICK=Choose an option [0-8]: "
if "%PICK%"=="1" goto launch_series_s
if "%PICK%"=="2" goto launch_series_x
if "%PICK%"=="3" (
    call :wizard_paths
    goto main_menu
)
if "%PICK%"=="4" goto menu_presets
if "%PICK%"=="5" goto menu_settings_editor
if "%PICK%"=="6" goto menu_options
if "%PICK%"=="7" goto menu_health
if "%PICK%"=="8" goto clear_cache
if "%PICK%"=="0" exit /b 0
goto main_menu

:launch_series_s
set "CONSOLE_MODE=series-s"
goto do_launch

:launch_series_x
set "CONSOLE_MODE=series-x"
goto do_launch

:do_launch
call :probe_status
if not "%FG_MODE%"=="off" (
    if "%SL_STAT%"=="[MISSING]" goto warn_missing_fg
    if "%MFG_UNLOCKER%"=="on" if "%MFG_STAT%"=="[MISSING]" if not "%FG_MODE%"=="2x" goto warn_missing_fg
)
goto run_game_now

:warn_missing_fg
cls
echo [WARNING] Frame Generation ^(%FG_MODE%^) requires NVIDIA Streamline DLLs in:
echo   "%ROOT%streamline\"
echo and ^(for RTX 20/30 MFG x3/x4^) MFGUnlocker.dll in:
echo   "%ROOT%mfg\"
echo.
echo Current status: DLSS %DLSS_STAT% ^| Streamline %SL_STAT% ^| MFG %MFG_STAT%
echo.
echo   [D] Auto-Download ^& Verify Missing NVIDIA Runtimes Now ^(DLSS + Streamline + MFG^)
echo   [N] Launch Native instead ^(FG=off temporarily for this launch^)
echo   [G] Open MFG_STREAMLINE_SETUP.md Guide
echo   [C] Continue launching with %FG_MODE% anyway
echo   [B] Back to Main Menu
echo.
set "FGPICK="
set /p "FGPICK=Select [D/N/G/C/B]: "
if /i "%FGPICK%"=="D" (
    call :download_runtimes NVIDIA_PACK
    goto main_menu
)
if /i "%FGPICK%"=="N" (
    set "TEMP_FG_OFF=1"
    goto run_game_now
)
if /i "%FGPICK%"=="G" (
    if exist "%ROOT%MFG_STREAMLINE_SETUP.md" start "" notepad "%ROOT%MFG_STREAMLINE_SETUP.md"
    goto main_menu
)
if /i "%FGPICK%"=="C" goto run_game_now
goto main_menu

:run_game_now
cls
if not exist "%SCARLETT_EXE%" (
    echo [ERROR] Executable not found:
    echo   "%SCARLETT_EXE%"
    pause
    goto main_menu
)
setlocal DisableDelayedExpansion
set "LARP_GAME_DIR=%GTA_DIR%"
set "LARP_HARDWARE_PROFILE=%HW_PROFILE%"
set "LARP_PERSIA_VRS=%VRS_MODE%"
set "LARP_ASYNC_COMPUTE=%ASYNC_COMPUTE%"

if "%DLSS_PRESET%"=="k" (
    set "LARP_DLSS_PRESET=K"
) else (
    set "LARP_DLSS_PRESET="
)

if "%OVERLAY_MODE%"=="compact" (
    set "LARP_PERF_OVERLAY=simple"
) else (
    set "LARP_PERF_OVERLAY=%OVERLAY_MODE%"
)

if exist "%ROOT%dlss\nvngx_dlss.dll" (
    set "LARP_DLSS_PATH=%ROOT%dlss"
)
if exist "%ROOT%streamline\sl.interposer.dll" (
    set "LARP_STREAMLINE_DIR=%ROOT%streamline"
)
if exist "%ROOT%fsr\amd_fidelityfx_loader_dx12.dll" (
    set "LARP_FSR_PATH=%ROOT%fsr"
)

set "EFFECTIVE_FG=%FG_MODE%"
if "%TEMP_FG_OFF%"=="1" set "EFFECTIVE_FG=off"

if "%EFFECTIVE_FG%"=="off" (
    set "LARP_FRAME_GENERATION=off"
    set "LARP_MFG_UNLOCKER="
) else (
    set "LARP_FRAME_GENERATION=%EFFECTIVE_FG%"
    set "LARP_FRAME_GENERATOR=dlss"
    if "%MFG_UNLOCKER%"=="on" if exist "%ROOT%mfg\MFGUnlocker.dll" (
        set "LARP_MFG_UNLOCKER=%ROOT%mfg\MFGUnlocker.dll"
    ) else (
        set "LARP_MFG_UNLOCKER="
    )
)

echo Launching PERSIA DZ v1.0 ^(%CONSOLE_MODE%^)...
echo   EXE     : "%SCARLETT_EXE%"
echo   Profile : %LARP_HARDWARE_PROFILE% ^| FG=%EFFECTIVE_FG% ^| DLSS=%DLSS_PRESET% ^| VRS=%LARP_PERSIA_VRS%
echo.
pushd "%ROOT%" >nul 2>&1
"%PERSIA_EXE%" run "%SCARLETT_EXE%" --execute --console %CONSOLE_MODE%
set "EXIT_CODE=%ERRORLEVEL%"
popd >nul 2>&1
endlocal & set "LAST_EXIT=%EXIT_CODE%"
set "TEMP_FG_OFF="
if not "%LAST_EXIT%"=="0" (
    echo.
    echo [ERROR] persia.exe exited with code %LAST_EXIT%.
    pause
)
goto main_menu

:wizard_gpu
cls
echo ============================================================================
echo   PERSIA DZ v1.0 - First-Run GPU ^& Runtime Wizard
echo ============================================================================
echo Select your GPU vendor:
echo   [1] NVIDIA ^(GeForce RTX / GTX^)
echo   [2] AMD    ^(Radeon RX^)
echo   [3] INTEL  ^(Arc / Integrated^)
echo.
set "GPUPICK="
set /p "GPUPICK=GPU [1-3]: "
set "GPU_TIER=low"
set "UPSCALER_REC=dlss"
set "UPSCALER_MODE_REC=performance"
set "CONSOLE_DEFAULT=series-s"

if "%GPUPICK%"=="2" goto gpu_amd
if "%GPUPICK%"=="3" goto gpu_intel

set "GPU_VENDOR=NVIDIA"
echo.
echo Select your NVIDIA VRAM tier:
echo   [1] 6-8 GB Low-End  ^(RTX 3050 6GB, 2060, 3060, 4050 - Series S + MFG 3x^)
echo   [2] 10 GB+ High-End ^(RTX 3080, 4070, 4080, 5070+  - Series X + MFG 3x^)
echo.
set "VRAMPICK="
set /p "VRAMPICK=VRAM tier [1-2]: "
if "%VRAMPICK%"=="2" (
    set "GPU_TIER=high"
    set "CONSOLE_DEFAULT=series-x"
    set "HW_PROFILE=auto"
    set "UPSCALER_MODE_REC=quality"
) else (
    set "GPU_TIER=low"
    set "CONSOLE_DEFAULT=series-s"
    set "HW_PROFILE=persia"
    set "UPSCALER_MODE_REC=performance"
)
set "UPSCALER_REC=dlss"
set "DLSS_PRESET=k"
set "FG_MODE=3x"
set "MFG_UNLOCKER=on"
set "VRS_MODE=0"
set "ASYNC_COMPUTE=1"
goto gpu_apply_confirm

:gpu_amd
set "GPU_VENDOR=AMD"
echo.
echo Select your AMD Radeon VRAM tier:
echo   [1] 6-8 GB Low-End  ^(RX 6600, 7600 - Series S, FSR Performance, MFG OFF^)
echo   [2] 10 GB+ High-End ^(RX 6700 XT, 7800 XT+ - Series X, FSR Quality, MFG OFF^)
echo.
set "VRAMPICK="
set /p "VRAMPICK=VRAM tier [1-2]: "
if "%VRAMPICK%"=="2" (
    set "GPU_TIER=high"
    set "CONSOLE_DEFAULT=series-x"
    set "HW_PROFILE=auto"
    set "UPSCALER_MODE_REC=quality"
) else (
    set "GPU_TIER=low"
    set "CONSOLE_DEFAULT=series-s"
    set "HW_PROFILE=persia"
    set "UPSCALER_MODE_REC=performance"
)
set "UPSCALER_REC=fsr"
set "DLSS_PRESET=default"
set "FG_MODE=off"
set "MFG_UNLOCKER=off"
set "VRS_MODE=0"
set "ASYNC_COMPUTE=1"
goto gpu_apply_confirm

:gpu_intel
set "GPU_VENDOR=INTEL"
set "GPU_TIER=low"
set "CONSOLE_DEFAULT=series-s"
set "HW_PROFILE=persia"
set "UPSCALER_REC=fsr"
set "UPSCALER_MODE_REC=performance"
set "DLSS_PRESET=default"
set "FG_MODE=off"
set "MFG_UNLOCKER=off"
set "VRS_MODE=0"
set "ASYNC_COMPUTE=1"

:gpu_apply_confirm
call :save_config
call :find_settings_ini
echo.
echo Recommended runtime summary:
echo   GPU=%GPU_VENDOR% ^(%GPU_TIER%^) ^| Console=%CONSOLE_DEFAULT% ^| Profile=%HW_PROFILE%
echo   Upscaler=%UPSCALER_REC% ^(%UPSCALER_MODE_REC%^) ^| FG=%FG_MODE% ^| Unlocker=%MFG_UNLOCKER% ^| VRS=OFF
echo.
set "APPLY_YN="
set /p "APPLY_YN=Write recommended values to settings.ini (creates .bak first)? [Y/N]: "
if /i not "%APPLY_YN%"=="Y" goto gpu_check_dlls
if "%GPU_VENDOR%"=="NVIDIA" if "%GPU_TIER%"=="low" if exist "%ROOT%presets\persia_rtx3050_6gb_mfg3x.ini" (
    call :apply_preset_file "%ROOT%presets\persia_rtx3050_6gb_mfg3x.ini"
    goto gpu_check_dlls
)
call :write_ini_batch "%GPU_VENDOR%" "%UPSCALER_REC%" "%UPSCALER_MODE_REC%" "%FG_MODE%"
:gpu_check_dlls
call :probe_status
if "%GPU_VENDOR%"=="NVIDIA" (
    if "%DLSS_STAT%"=="[MISSING]" goto ask_dl_first
    if "%SL_STAT%"=="[MISSING]" goto ask_dl_first
    if "%MFG_STAT%"=="[MISSING]" goto ask_dl_first
) else (
    if "%FSR_STAT%"=="[MISSING]" goto ask_dl_first
)
exit /b 0

:ask_dl_first
echo.
set "DL_YN="
set /p "DL_YN=Required %GPU_VENDOR% runtime DLLs are missing. Download & verify them now? [Y/N]: "
if /i "%DL_YN%"=="Y" (
    if "%GPU_VENDOR%"=="NVIDIA" (
        call :download_runtimes NVIDIA_PACK
    ) else (
        call :download_runtimes AMD_PACK
    )
)
exit /b 0

:wizard_paths
cls
echo ============================================================================
echo   PERSIA DZ v1.0 - Path Setup Wizard
echo ============================================================================
echo Paste or drag-and-drop your GTA root folder ^(e.g. C:\GTA^).
echo.
:ask_gta_dir
set "IN_GTA="
set /p "IN_GTA=GTA Folder [%GTA_DIR%]: "
if not defined IN_GTA set "IN_GTA=%GTA_DIR%"
if not defined IN_GTA goto ask_gta_dir
set "IN_GTA=%IN_GTA:"=%"
if "%IN_GTA:~-1%"=="\" set "IN_GTA=%IN_GTA:~0,-1%"
if not exist "%IN_GTA%" (
    echo [ERROR] Folder does not exist: "%IN_GTA%"
    goto ask_gta_dir
)
set "GTA_DIR=%IN_GTA%"
set "AUTO_EXE=%GTA_DIR%\game_scarlett_master.exe"
if exist "%AUTO_EXE%" (
    echo [OK] Found "%AUTO_EXE%"
    set "SCARLETT_EXE=%AUTO_EXE%"
    goto confirm_save_paths
)
:ask_scarlett_exe
echo [WARN] game_scarlett_master.exe not found inside "%GTA_DIR%".
echo Paste or drag-and-drop full path to game_scarlett_master.exe:
set "IN_EXE="
set /p "IN_EXE=Title EXE [%SCARLETT_EXE%]: "
if not defined IN_EXE set "IN_EXE=%SCARLETT_EXE%"
if not defined IN_EXE goto ask_scarlett_exe
set "IN_EXE=%IN_EXE:"=%"
if not exist "%IN_EXE%" (
    echo [ERROR] File does not exist: "%IN_EXE%"
    goto ask_scarlett_exe
)
set "SCARLETT_EXE=%IN_EXE%"

:confirm_save_paths
call :save_config
echo.
echo Saved configuration to persia_config.cmd.
timeout /t 1 >nul 2>&1
exit /b 0

:menu_presets
cls
call :find_settings_ini
echo ============================================================================
echo   Apply PERSIA Preset ^(Non-Destructive: Backs up settings.ini -^> .bak^)
echo ============================================================================
echo   Target settings file: "%SETTINGS_INI%"
echo.
echo   [1] PERSIA RTX 3050 6GB ^(MFG x3^) - Performance DLSS, Preset K, VRS OFF, MFG 3x
echo   [2] PERSIA RTX 3050 6GB ^(Native / No FG^) - Same low-VRAM profile, FG OFF
echo   [3] Re-Run First-Run GPU Wizard ^(NVIDIA / AMD / INTEL + Recommended INI^)
echo   [0] Back
echo.
set "PRESET_PICK="
set /p "PRESET_PICK=Select [0-3]: "
if "%PRESET_PICK%"=="0" goto main_menu
if "%PRESET_PICK%"=="3" (
    call :wizard_gpu
    goto main_menu
)
set "SRC_PRESET="
if "%PRESET_PICK%"=="1" set "SRC_PRESET=%ROOT%presets\persia_rtx3050_6gb_mfg3x.ini"
if "%PRESET_PICK%"=="2" set "SRC_PRESET=%ROOT%presets\persia_rtx3050_6gb_native.ini"
if not defined SRC_PRESET goto menu_presets
if not exist "%SRC_PRESET%" (
    echo [ERROR] Preset file missing: "%SRC_PRESET%"
    pause
    goto menu_presets
)
call :apply_preset_file "%SRC_PRESET%"
if "%PRESET_PICK%"=="1" (
    set "FG_MODE=3x"
    set "MFG_UNLOCKER=on"
    call :save_config
)
if "%PRESET_PICK%"=="2" (
    set "FG_MODE=off"
    call :save_config
)
pause
goto main_menu

:apply_preset_file
set "TARGET_PRESET=%~1"
for %%I in ("%SETTINGS_INI%") do set "SETTINGS_DIR=%%~dpI"
if not exist "%SETTINGS_DIR%" mkdir "%SETTINGS_DIR%" >nul 2>&1
if exist "%SETTINGS_INI%" (
    copy /y "%SETTINGS_INI%" "%SETTINGS_INI%.bak" >nul 2>&1
    echo [OK] Backed up previous settings to "%SETTINGS_INI%.bak"
)
copy /y "%TARGET_PRESET%" "%SETTINGS_INI%" >nul 2>&1
if "%ERRORLEVEL%"=="0" (
    echo [OK] Applied preset to "%SETTINGS_INI%"
) else (
    echo [ERROR] Failed to write "%SETTINGS_INI%"
)
exit /b 0

:menu_settings_editor
cls
call :find_settings_ini
call :run_ps SHOW_INI "%SETTINGS_INI%"
echo ============================================================================
echo   Direct CMD Settings Editor ^& Notepad   ^(Target: %SETTINGS_INI%^)
echo ============================================================================
echo   [1] Resolution            ^(current: %INI_RESOLUTION%^)
echo   [2] Upscaler              ^(current: %INI_UPSCALER%^)
echo   [3] Upscaler Mode         ^(current: %INI_UPSCALER_MODE%^)
echo   [4] Frame Generation      ^(current: %INI_FRAME_GEN%^)
echo   [5] Frame Generator       ^(current: %INI_FRAME_GEN_SRC%^)
echo   [6] Texture Detail        ^(current: %INI_TEX_DETAIL%^)
echo   [7] Draw Scale            ^(current: %INI_DRAW_SCALE%^)
echo   [8] Crowd ^& Traffic       ^(current: %INI_CROWD% / %INI_TRAFFIC%^)
echo   [9] VRS ^& Sharpening      ^(current: vrs=%INI_VRS% / sharp=%INI_SHARP%^)
echo   [N] Open settings.ini in Notepad ^(All advanced keys^)
echo   [0] Back to Main Menu
echo.
set "EDPICK="
set /p "EDPICK=Edit [0-9 / N]: "
if "%EDPICK%"=="0" goto main_menu
if /i "%EDPICK%"=="N" (
    if not exist "%SETTINGS_INI%" (
        echo [INFO] settings.ini does not exist yet. Run the game or apply a preset first.
        pause
        goto menu_settings_editor
    )
    start "" notepad "%SETTINGS_INI%"
    goto menu_settings_editor
)
if "%EDPICK%"=="1" call :edit_key_choice picture resolution "1920x1080 1664x936 1600x900 1280x720 2560x1440"
if "%EDPICK%"=="2" call :edit_key_choice picture upscaler "dlss fsr xess off"
if "%EDPICK%"=="3" call :edit_key_choice picture upscaler_mode "performance balanced quality native ultra_quality ultra_performance"
if "%EDPICK%"=="4" call :edit_key_choice picture frame_generation "off 2x 3x 4x"
if "%EDPICK%"=="5" call :edit_key_choice picture frame_generator "dlss fsr xess"
if "%EDPICK%"=="6" call :edit_key_choice picture texture_detail "full 1_level_down 2_levels_down"
if "%EDPICK%"=="7" call :edit_key_choice picture draw_scale "70%% 80%% 90%% 100%%"
if "%EDPICK%"=="8" (
    call :edit_key_choice picture crowd_density "25%% 50%% 75%% 100%%"
    call :edit_key_choice picture traffic_density "25%% 50%% 75%% 100%%"
)
if "%EDPICK%"=="9" (
    call :edit_key_choice untested vrs_enabled "off on"
    call :edit_key_choice picture upscaler_sharpening "off 0.1 0.2 0.3 0.5 0.8 1"
)
goto menu_settings_editor

:edit_key_choice
set "ED_SEC=%~1"
set "ED_KEY=%~2"
set "ED_LIST=%~3"
echo.
echo Choices for [%ED_SEC%] %ED_KEY%: %ED_LIST%
echo ^(Note: use spaces as shown if needed, e.g. "ultra quality", "1 level down"^)
set "ED_VAL="
set /p "ED_VAL=Enter value for %ED_KEY% (blank=cancel): "
if not defined ED_VAL exit /b 0
set "ED_VAL=%ED_VAL:_= %"
call :run_ps SET_INI "%SETTINGS_INI%" "%ED_SEC%" "%ED_KEY%=%ED_VAL%"
exit /b 0

:menu_options
cls
call :probe_status
echo ============================================================================
echo   Customize Runtime Options ^(Saved to persia_config.cmd^)
echo ============================================================================
echo   [1] Cycle Frame Generation / MFG : %FG_MODE%   ^(off -^> 2x -^> 3x -^> 4x^)
echo   [2] Toggle MFG Unlocker          : %MFG_UNLOCKER%
echo   [3] Toggle Hardware Profile      : %HW_PROFILE% ^(auto / persia^)
echo   [4] Toggle DLSS Preset           : %DLSS_PRESET% ^(k / default^)
echo   [5] Toggle VRS                   : %VRS_LABEL%   ^(default OFF for sharp geo^)
echo   [6] Toggle Async Compute         : %ASYNC_LABEL%
echo   [7] Cycle F9 Overlay             : %OVERLAY_MODE% ^(full / compact / off^)
echo   [0] Back to Main Menu
echo.
set "OPTPICK="
set /p "OPTPICK=Toggle [0-7]: "
if "%OPTPICK%"=="1" call :cycle_fg
if "%OPTPICK%"=="2" call :toggle_var MFG_UNLOCKER on off
if "%OPTPICK%"=="3" call :toggle_var HW_PROFILE auto persia
if "%OPTPICK%"=="4" call :toggle_var DLSS_PRESET k default
if "%OPTPICK%"=="5" call :toggle_var VRS_MODE 0 1
if "%OPTPICK%"=="6" call :toggle_var ASYNC_COMPUTE 1 0
if "%OPTPICK%"=="7" call :cycle_overlay
if "%OPTPICK%"=="0" (
    call :save_config
    goto main_menu
)
call :save_config
goto menu_options

:menu_health
cls
call :probe_status
echo ============================================================================
echo   Runtime Auto-Downloader ^& Health Check
echo ============================================================================
echo   Windows HAGS ^(HwSchMode=2^)        : %HAGS_STAT%
echo     Path: Settings -^> System -^> Display -^> Graphics -^> Default graphics settings
echo.
echo   Target folder: %ROOT%
echo   - dlss\nvngx_dlss.dll              : %DLSS_STAT%
echo   - streamline\sl.interposer.dll     : %SL_STAT%
echo   - streamline\sl.dlss_g.dll         : %SL_DLSSG_STAT%
echo   - mfg\MFGUnlocker.dll              : %MFG_STAT%
echo   - fsr\amd_fidelityfx_loader_dx12.dll : %FSR_STAT%
echo   - D3D12\D3D12Core.dll              : %D3D12_STAT%
echo   - SDL3.dll                         : %SDL3_STAT%
echo ============================================================================
echo   [1] Auto-Download NVIDIA Pack   ^(DLSS + Streamline 2.14.16 + MFG-Unlocker 1.7.3 + D3D12 + SDL3^)
echo   [2] Auto-Download AMD/Intel Pack ^(FSR 2.4.0 + D3D12 + SDL3^)
echo   [3] Auto-Download MFG-Unlocker v1.7.3 Only ^(mfg\MFGUnlocker.dll^)
echo   [A] Create empty dlss\ streamline\ mfg\ fsr\ D3D12\ folders
echo   [B] Open MFG_STREAMLINE_SETUP.md in Notepad
echo   [C] Open NVIDIA Streamline Releases in Browser
echo   [0] Back to Main Menu
echo.
set "HPICK="
set /p "HPICK=Choose [1/2/3/A/B/C/0]: "
if "%HPICK%"=="1" (
    call :download_runtimes NVIDIA_PACK
    goto menu_health
)
if "%HPICK%"=="2" (
    call :download_runtimes AMD_PACK
    goto menu_health
)
if "%HPICK%"=="3" (
    call :download_runtimes MFG_ONLY
    goto menu_health
)
if /i "%HPICK%"=="A" (
    for %%D in (dlss streamline mfg fsr D3D12) do (
        if not exist "%ROOT%%%D" mkdir "%ROOT%%%D" >nul 2>&1
    )
    echo [OK] Created folders next to persia.exe.
    pause
    goto menu_health
)
if /i "%HPICK%"=="B" (
    if exist "%ROOT%MFG_STREAMLINE_SETUP.md" (
        start "" notepad "%ROOT%MFG_STREAMLINE_SETUP.md"
    ) else (
        echo [WARN] MFG_STREAMLINE_SETUP.md not found next to PERSIA-DZ.cmd.
        pause
    )
    goto menu_health
)
if /i "%HPICK%"=="C" (
    start "" "https://github.com/NVIDIA-RTX/Streamline/releases"
    goto menu_health
)
if "%HPICK%"=="0" goto main_menu
goto menu_health

:download_runtimes
echo.
echo Starting SHA-256 verified runtime download ^(%~1^)...
call :run_ps DOWNLOAD "%~1"
if errorlevel 1 (
    echo [WARN] Download or verification reported an error. Check your internet connection or MFG_STREAMLINE_SETUP.md.
) else (
    echo [OK] Runtime installation verified.
)
pause
exit /b 0

:clear_cache
cls
echo ============================================================================
echo   Clear Shader ^& Translation Cache
echo ============================================================================
echo This clears "%LOCALAPPDATA%\larp\cache" ^(and portable "%ROOT%cache" if used^).
echo Your savegames and settings.ini in "%LOCALAPPDATA%\larp\data" are NEVER touched.
echo.
set "YN="
set /p "YN=Are you sure? [Y/N]: "
if /i not "%YN%"=="Y" goto main_menu
if exist "%LOCALAPPDATA%\larp\cache" (
    rmdir /s /q "%LOCALAPPDATA%\larp\cache" >nul 2>&1
    mkdir "%LOCALAPPDATA%\larp\cache" >nul 2>&1
    echo [OK] Cleared "%LOCALAPPDATA%\larp\cache"
)
if exist "%ROOT%cache" (
    rmdir /s /q "%ROOT%cache" >nul 2>&1
    mkdir "%ROOT%cache" >nul 2>&1
    echo [OK] Cleared portable "%ROOT%cache"
)
pause
goto main_menu

:write_ini_batch
call :run_ps APPLY_GPU "%SETTINGS_INI%" "%~1|%~2|%~3|%~4"
exit /b 0

:run_ps
setlocal
set "PERSIA_SCRIPT=%~f0"
set "PERSIA_ROOT=%ROOT%"
set "PERSIA_ACTION=%~1"
set "PERSIA_ARG1=%~2"
set "PERSIA_ARG2=%~3"
set "PERSIA_ARG3=%~4"
if /i "%PERSIA_ACTION%"=="SHOW_INI" (
    for /f "usebackq tokens=1,* delims==" %%A in (`powershell -NoProfile -ExecutionPolicy Bypass -Command "$c=[IO.File]::ReadAllText($env:PERSIA_SCRIPT);$i=$c.LastIndexOf('###PERSIA_PS_START');& ([scriptblock]::Create($c.Substring($i)))"`) do (
        set "%%A=%%B"
    )
    endlocal & (
        set "INI_RESOLUTION=%INI_RESOLUTION%"
        set "INI_UPSCALER=%INI_UPSCALER%"
        set "INI_UPSCALER_MODE=%INI_UPSCALER_MODE%"
        set "INI_FRAME_GEN=%INI_FRAME_GEN%"
        set "INI_FRAME_GEN_SRC=%INI_FRAME_GEN_SRC%"
        set "INI_TEX_DETAIL=%INI_TEX_DETAIL%"
        set "INI_DRAW_SCALE=%INI_DRAW_SCALE%"
        set "INI_CROWD=%INI_CROWD%"
        set "INI_TRAFFIC=%INI_TRAFFIC%"
        set "INI_VRS=%INI_VRS%"
        set "INI_SHARP=%INI_SHARP%"
    )
    exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -Command "$c=[IO.File]::ReadAllText($env:PERSIA_SCRIPT);$i=$c.LastIndexOf('###PERSIA_PS_START');if($i -lt 0){exit 1};& ([scriptblock]::Create($c.Substring($i)))"
set "PS_ERR=%ERRORLEVEL%"
endlocal & exit /b %PS_ERR%

:load_defaults
set "GPU_VENDOR="
set "GPU_TIER=low"
set "CONSOLE_DEFAULT=series-s"
set "GTA_DIR="
set "SCARLETT_EXE="
set "HW_PROFILE=auto"
set "FG_MODE=3x"
set "MFG_UNLOCKER=on"
set "DLSS_PRESET=k"
set "VRS_MODE=0"
set "ASYNC_COMPUTE=1"
set "OVERLAY_MODE=full"
exit /b 0

:save_config
(
    echo @echo off
    echo set "GPU_VENDOR=%GPU_VENDOR%"
    echo set "GPU_TIER=%GPU_TIER%"
    echo set "CONSOLE_DEFAULT=%CONSOLE_DEFAULT%"
    echo set "GTA_DIR=%GTA_DIR%"
    echo set "SCARLETT_EXE=%SCARLETT_EXE%"
    echo set "HW_PROFILE=%HW_PROFILE%"
    echo set "FG_MODE=%FG_MODE%"
    echo set "MFG_UNLOCKER=%MFG_UNLOCKER%"
    echo set "DLSS_PRESET=%DLSS_PRESET%"
    echo set "VRS_MODE=%VRS_MODE%"
    echo set "ASYNC_COMPUTE=%ASYNC_COMPUTE%"
    echo set "OVERLAY_MODE=%OVERLAY_MODE%"
) > "%CFG_FILE%"
exit /b 0

:find_settings_ini
set "SETTINGS_INI="
if exist "%ROOT%data\settings.ini" (
    set "SETTINGS_INI=%ROOT%data\settings.ini"
    exit /b 0
)
for /d %%D in ("%ROOT%data\*") do (
    if exist "%%~fD\settings.ini" (
        set "SETTINGS_INI=%%~fD\settings.ini"
        exit /b 0
    )
)
for /d %%D in ("%LOCALAPPDATA%\larp\data\*") do (
    if exist "%%~fD\settings.ini" (
        set "SETTINGS_INI=%%~fD\settings.ini"
        exit /b 0
    )
)
set "SETTINGS_INI=%LOCALAPPDATA%\larp\data\7952987A\settings.ini"
exit /b 0

:probe_status
if "%VRS_MODE%"=="1" (set "VRS_LABEL=ON") else (set "VRS_LABEL=OFF")
if "%ASYNC_COMPUTE%"=="1" (set "ASYNC_LABEL=ON") else (set "ASYNC_LABEL=OFF")
if exist "%ROOT%dlss\nvngx_dlss.dll" (set "DLSS_STAT=[OK]") else (set "DLSS_STAT=[MISSING]")
if exist "%ROOT%streamline\sl.interposer.dll" (set "SL_STAT=[OK]") else (set "SL_STAT=[MISSING]")
if exist "%ROOT%streamline\sl.dlss_g.dll" (set "SL_DLSSG_STAT=[OK]") else (set "SL_DLSSG_STAT=[MISSING]")
if exist "%ROOT%mfg\MFGUnlocker.dll" (set "MFG_STAT=[OK]") else (set "MFG_STAT=[MISSING]")
if exist "%ROOT%fsr\amd_fidelityfx_loader_dx12.dll" (set "FSR_STAT=[OK]") else (set "FSR_STAT=[MISSING]")
if exist "%ROOT%D3D12\D3D12Core.dll" (set "D3D12_STAT=[OK]") else (set "D3D12_STAT=[MISSING]")
if exist "%ROOT%SDL3.dll" (set "SDL3_STAT=[OK]") else (set "SDL3_STAT=[MISSING]")
set "HAGS_STAT=[WARN] Disabled (enable in Display Settings)"
for /f "tokens=3" %%A in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" /v HwSchMode ^<nul 2^>nul') do (
    if /i "%%A"=="0x2" set "HAGS_STAT=[OK] Enabled"
    if "%%A"=="2" set "HAGS_STAT=[OK] Enabled"
)
exit /b 0

:toggle_var
call set "CUR_VAL=%%%~1%%"
if /i "%CUR_VAL%"=="%~2" (
    set "%~1=%~3"
) else (
    set "%~1=%~2"
)
exit /b 0

:cycle_fg
if /i "%FG_MODE%"=="off" (set "FG_MODE=2x" & exit /b 0)
if /i "%FG_MODE%"=="2x" (set "FG_MODE=3x" & exit /b 0)
if /i "%FG_MODE%"=="3x" (set "FG_MODE=4x" & exit /b 0)
set "FG_MODE=off"
exit /b 0

:cycle_overlay
if /i "%OVERLAY_MODE%"=="full" (set "OVERLAY_MODE=compact" & exit /b 0)
if /i "%OVERLAY_MODE%"=="compact" (set "OVERLAY_MODE=off" & exit /b 0)
set "OVERLAY_MODE=full"
exit /b 0

:eof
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
        foreach ($line in [IO.File]::ReadAllLines($path, [Text.UTF8Encoding]::new($false))) {
            $list.Add($line)
        }
    } else {
        foreach ($line in @('; PERSIA DZ v1.0 settings.ini', '', '[picture]', '', '[untested]', '')) {
            $list.Add($line)
        }
    }
    return ,$list
}

function Set-IniValue([System.Collections.Generic.List[string]]$lines, [string]$section, [string]$key, [string]$val) {
    $secHeader = "[$section]"
    $secIdx = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i].Trim().ToLowerInvariant() -eq $secHeader.ToLowerInvariant()) { $secIdx = $i; break }
    }
    if ($secIdx -lt 0) {
        $lines.Add('')
        $lines.Add($secHeader)
        $secIdx = $lines.Count - 1
    }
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
    if (Test-Path -LiteralPath $path) {
        Copy-Item -LiteralPath $path -Destination ($path + '.bak') -Force
    }
    [IO.File]::WriteAllLines($path, $lines, [Text.UTF8Encoding]::new($false))
}

if ($action -eq 'SHOW_INI') {
    $m = Get-IniMap $arg1
    $g = { param($k, $d) if ($m.ContainsKey($k)) { $m[$k] } else { $d } }
    Write-Output ('INI_RESOLUTION=' + (& $g 'resolution' 'default'))
    Write-Output ('INI_UPSCALER=' + (& $g 'upscaler' 'default'))
    Write-Output ('INI_UPSCALER_MODE=' + (& $g 'upscaler_mode' 'default'))
    Write-Output ('INI_FRAME_GEN=' + (& $g 'frame_generation' 'default'))
    Write-Output ('INI_FRAME_GEN_SRC=' + (& $g 'frame_generator' 'default'))
    Write-Output ('INI_TEX_DETAIL=' + (& $g 'texture_detail' 'default'))
    Write-Output ('INI_DRAW_SCALE=' + (& $g 'draw_scale' 'default'))
    Write-Output ('INI_CROWD=' + (& $g 'crowd_density' 'default'))
    Write-Output ('INI_TRAFFIC=' + (& $g 'traffic_density' 'default'))
    Write-Output ('INI_VRS=' + (& $g 'vrs_enabled' 'default'))
    Write-Output ('INI_SHARP=' + (& $g 'upscaler_sharpening' 'default'))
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
    Set-IniValue $lines 'picture' 'resolution' '1920x1080'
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
    }
    $sel = switch ($arg1) {
        'NVIDIA_PACK' { @('D3D12','DLSS','Streamline','MFG','SDL3') }
        'AMD_PACK'    { @('D3D12','FSR','SDL3') }
        'MFG_ONLY'    { @('MFG') }
        default       { throw "Unknown runtime pack: $arg1" }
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
                $staged = Join-Path $stage $f.Name
                if ($zip) {
                    $entry = $zip.GetEntry($f.Src)
                    if (-not $entry) { throw "$name archive missing $($f.Src)" }
                    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $staged, $true)
                } else {
                    Fetch-Url ($p.Base + '/' + $f.Src) $staged
                }
                $actualFile = Get-Sha256 $staged
                if ($actualFile -ne $f.Sha) { throw "$name file $($f.Name) SHA-256 mismatch ($actualFile vs $($f.Sha))" }
                Copy-Item -LiteralPath $staged -Destination (Join-Path $destDir $f.Name) -Force
                Write-Host "  Installed $($f.Name) (SHA-256 verified)"
            }
        } finally {
            if ($zip) { $zip.Dispose() }
            Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
    exit 0
}
