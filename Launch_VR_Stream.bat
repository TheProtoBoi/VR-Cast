@echo off
setlocal EnableDelayedExpansion
title Android Wireless Pair and Stream Launcher
cd /d "%~dp0"

:: Direct paths to tools in the same folder as this script (or fallback to your Downloads folder)
set "APP_DIR=%~dp0"
if not exist "%APP_DIR%adb.exe" set "APP_DIR=C:\Users\Aiden\Downloads\scrcpy-win64-v4.1\scrcpy-win64-v4.1\"

set "ADB=%APP_DIR%adb.exe"
set "SCRCPY=%APP_DIR%scrcpy.exe"
set "FFPLAY=%APP_DIR%ffplay.exe"

echo ========================================================
echo        ANDROID WIRELESS PAIR AND STREAM LAUNCHER
echo ========================================================
echo.
echo Choose an option:
echo  1. Pair a new device (One-Time Setup)
echo  2. Connect and Launch Stream (scrcpy)
echo  3. Launch LIV Camera Receiver (Quest 3S Clean Camera)
echo.
set "CHOICE="
set /p CHOICE="Select (1, 2, or 3): "

if "%CHOICE%"=="1" goto PAIR_DEVICE
if "%CHOICE%"=="2" goto LAUNCH_STREAM
if "%CHOICE%"=="3" goto RUN_LIV_CAMERA
goto END

:PAIR_DEVICE
echo.
echo --------------------------------------------------------
echo Step 1: Open Developer Options -^> Wireless Debugging
echo Step 2: Tap "Pair device with pairing code"
echo --------------------------------------------------------
echo.
set "PAIR_IP="
set "PAIR_PORT="
set "CODE="
set /p PAIR_IP="Enter Device IP Address (e.g. 192.168.3.216): "
set /p PAIR_PORT="Enter 5-digit Pairing Port: "
set /p CODE="Enter 6-digit Pairing Code: "

:: Strip accidental spaces
set "PAIR_IP=%PAIR_IP: =%"
set "PAIR_PORT=%PAIR_PORT: =%"
set "CODE=%CODE: =%"

if "%PAIR_IP%"=="" goto BAD_INPUT
if "%PAIR_PORT%"=="" goto BAD_INPUT
if "%CODE%"=="" goto BAD_INPUT

>"%APP_DIR%device_ip.txt" echo %PAIR_IP%

echo.
echo Restarting ADB server and pairing with %PAIR_IP%:%PAIR_PORT%...
"%ADB%" kill-server >nul 2>&1
"%ADB%" pair "%PAIR_IP%:%PAIR_PORT%" "%CODE%"
if errorlevel 1 (
    echo.
    echo ========================================================
    echo ERROR: Pairing failed.
    echo - Check IP, 5-digit pairing port, and 6-digit code.
    echo - Ensure pairing screen did not time out or close.
    echo - Make sure PC and device are on the same Wi-Fi.
    echo ========================================================
    echo.
    goto END
)

echo.
echo Device successfully paired!
echo Press any key to continue to connection and streaming...
pause >nul
goto CONNECT_AND_RUN

:LAUNCH_STREAM
if not exist "%APP_DIR%device_ip.txt" (
    echo.
    echo No saved IP found. Please run Option 1 to pair first.
    echo.
    goto END
)
set "PAIR_IP="
set /p PAIR_IP=<"%APP_DIR%device_ip.txt"
set "PAIR_IP=%PAIR_IP: =%"

:CONNECT_AND_RUN
echo.
echo --------------------------------------------------------
echo Look at your Wireless Debugging MAIN screen on device.
echo Use the MAIN 5-digit port (NOT the pairing code port).
echo --------------------------------------------------------
echo Saved IP: %PAIR_IP%
set "NEW_IP="
set /p NEW_IP="Press ENTER to keep %PAIR_IP%, or enter new IP: "
if not "%NEW_IP%"=="" (
    set "NEW_IP=%NEW_IP: =%"
    set "PAIR_IP=!NEW_IP!"
    >"%APP_DIR%device_ip.txt" echo !PAIR_IP!
)

set "CONN_PORT="
set /p CONN_PORT="Enter 5-digit Main Wireless Debugging Port: "
set "CONN_PORT=%CONN_PORT: =%"
if "%CONN_PORT%"=="" goto BAD_INPUT

set "TARGET=%PAIR_IP%:%CONN_PORT%"

echo.
echo Connecting ADB to %TARGET%...
"%ADB%" disconnect "%TARGET%" >nul 2>&1
"%ADB%" connect "%TARGET%"

set "CONNECTED=0"
for /f "tokens=1,2" %%A in ('"%ADB%" devices') do (
    if "%%A"=="%TARGET%" if "%%B"=="device" set "CONNECTED=1"
)

if "%CONNECTED%"=="0" (
    echo.
    echo ========================================================
    echo ERROR: Device "%TARGET%" is not connected as "device".
    echo - Verify you entered the MAIN port, not the pairing port.
    echo - Check if the device shows "unauthorized" or "offline"
    echo   and accept any debugging prompt on the device screen.
    echo ========================================================
    echo.
    "%ADB%" devices
    goto END
)

echo Connected to %TARGET%!
echo.
echo Select Device Type to Stream:
echo  1. Phone / Tablet (Pixel 10a - Native Full Screen)
echo  2. VR Headset (Quest 3S - 16:9 Widescreen Crop)
echo  3. VR Headset (Quest 3S - LIV Camera Clean Feed)
echo.
set "DEV_TYPE="
set /p DEV_TYPE="Select (1, 2, or 3): "

echo.
echo Launching stream...

if "%DEV_TYPE%"=="2" goto RUN_QUEST
if "%DEV_TYPE%"=="3" goto RUN_LIV_CAMERA
goto RUN_PHONE

:RUN_QUEST
"%SCRCPY%" -s "%TARGET%" --audio-dup --crop 1600:900:200:300 -m 1280 --max-fps 60 -b 6M
goto AFTER_SCRCPY

:RUN_PHONE
"%SCRCPY%" -s "%TARGET%" --audio-dup -m 1280 --max-fps 60 -b 6M
goto AFTER_SCRCPY

:RUN_LIV_CAMERA
if not exist "%FFPLAY%" (
    echo.
    echo ========================================================
    echo ERROR: ffplay.exe was not found!
    echo Please place ffplay.exe inside:
    echo %APP_DIR%
    echo ========================================================
    echo.
    goto END
)

:: Auto-detect home 192.168.x.x IPv4 address (falls back to 192.168.0.109)
set "PC_IP=192.168.0.109"
for /f "tokens=2 delims=:" %%A in ('ipconfig ^| findstr /i "IPv4" ^| findstr "192.168."') do (
    set "TEMP_IP=%%A"
    set "PC_IP=!TEMP_IP: =!"
)

set "FULL_URL=rtmp://!PC_IP!:1935/live/stream"
set "SERVER_URL=rtmp://!PC_IP!:1935/live"

:: Automatically copy the full RTMP link to Windows Clipboard
<nul set /p="!FULL_URL!" | clip

echo.
echo ========================================================
echo          STARTING LOCAL LIV CAMERA RTMP RECEIVER
echo ========================================================
echo.
echo  [Auto-Generated RTMP Link - Copied to Clipboard!]
echo  Full URL:   !FULL_URL!
echo  Server URL: !SERVER_URL!
echo  Stream Key: stream
echo.
echo --------------------------------------------------------
echo Window Controls once stream appears:
echo  - Press F11, F, or Double-Click: Toggle Fullscreen
echo  - Drag window corners: Resize freely
echo  - Press ESC or Q: Close stream
echo --------------------------------------------------------
echo.
set "FS_FLAG="
set "FS_CHOICE="
set /p FS_CHOICE="Start directly in Fullscreen? (y/N): "
if /i "%FS_CHOICE%"=="y" set "FS_FLAG=-fs"

echo.
echo Waiting for LIV Hub stream...
echo (Keep this window open while starting the stream on Quest)
echo.

:: Start background F11-to-F hotkey watcher safely via single-line PowerShell
start "" /min powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -Command "Add-Type -AssemblyName System.Windows.Forms; $u = Add-Type -MemberDefinition '[DllImport(\"user32.dll\")] public static extern short GetAsyncKeyState(int v); [DllImport(\"user32.dll\")] public static extern IntPtr GetForegroundWindow(); [DllImport(\"user32.dll\",CharSet=CharSet.Auto)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int c);' -Name U -Namespace W -PassThru; $d = $false; Start-Sleep -Seconds 2; while (Get-Process ffplay -ErrorAction SilentlyContinue) { $k = ($u::GetAsyncKeyState(0x7A) -band 0x8000) -ne 0; if ($k -and -not $d) { $s = New-Object System.Text.StringBuilder 256; [void]$u::GetWindowText($u::GetForegroundWindow(), $s, 256); if ($s.ToString() -eq 'Quest 3S - LIV Camera') { [System.Windows.Forms.SendKeys]::SendWait('f') } }; $d = $k; Start-Sleep -Milliseconds 60 }"

"%FFPLAY%" %FS_FLAG% -x 1280 -y 720 -fflags nobuffer -flags low_delay -framedrop -window_title "Quest 3S - LIV Camera" -listen 1 -i rtmp://0.0.0.0:1935/live/stream

if errorlevel 1 (
    echo.
    echo ========================================================
    echo ERROR: ffplay closed with an error.
    echo Check if another program is already using port 1935.
    echo ========================================================
    echo.
)
goto END

:AFTER_SCRCPY
if errorlevel 1 (
    echo.
    echo ========================================================
    echo ERROR: Stream closed or connection failed.
    echo ========================================================
    echo.
)
goto END

:BAD_INPUT
echo.
echo ========================================================
echo ERROR: One or more required inputs were left blank.
echo ========================================================
echo.

:END
pause
