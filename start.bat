@echo off
setlocal enabledelayedexpansion

title CyberShield AI - Launcher

set "NO_BROWSER=0"
set "NO_PAUSE=0"
for %%A in (%*) do (
    if /I "%%~A"=="--no-browser" set "NO_BROWSER=1"
    if /I "%%~A"=="--no-pause" set "NO_PAUSE=1"
)

echo ===============================================================================
echo                    CYBERSHIELD AI - ONE-CLICK LAUNCHER
echo ===============================================================================
echo.

set "PROJECT_ROOT=%~dp0"
if "%PROJECT_ROOT:~-1%"=="\" set "PROJECT_ROOT=%PROJECT_ROOT:~0,-1%"

set "BACKEND_DIR=%PROJECT_ROOT%\backend"
set "FRONTEND_DIR=%PROJECT_ROOT%\frontend"
set "PID_FILE=%PROJECT_ROOT%\.cybershield_pids.json"

:: -----------------------------------------------------------------------------
:: 1. Validate Project Directories
:: -----------------------------------------------------------------------------
if not exist "%BACKEND_DIR%\app\main.py" (
    echo [ERROR] Backend entrypoint not found: "%BACKEND_DIR%\app\main.py"
    echo Please run start.bat from the CyberShield AI project root folder.
    echo.
    if "%NO_PAUSE%"=="0" pause
    exit /b 1
)

if not exist "%FRONTEND_DIR%\package.json" (
    echo [ERROR] Frontend package.json not found: "%FRONTEND_DIR%\package.json"
    echo Please run start.bat from the CyberShield AI project root folder.
    echo.
    if "%NO_PAUSE%"=="0" pause
    exit /b 1
)

:: -----------------------------------------------------------------------------
:: 2. Detect Python Environment and Verify Backend Dependencies
:: -----------------------------------------------------------------------------
set "PYTHON_EXE="
set "VENV_ACTIVATE="

if exist "%BACKEND_DIR%\venv\Scripts\python.exe" (
    set "PYTHON_EXE=%BACKEND_DIR%\venv\Scripts\python.exe"
    set "VENV_ACTIVATE=%BACKEND_DIR%\venv\Scripts\activate.bat"
    echo [INFO] Using backend virtual environment: "%BACKEND_DIR%\venv"
    goto :PYTHON_FOUND
)

if exist "%BACKEND_DIR%\.venv\Scripts\python.exe" (
    set "PYTHON_EXE=%BACKEND_DIR%\.venv\Scripts\python.exe"
    set "VENV_ACTIVATE=%BACKEND_DIR%\.venv\Scripts\activate.bat"
    echo [INFO] Using backend virtual environment: "%BACKEND_DIR%\.venv"
    goto :PYTHON_FOUND
)

if exist "%PROJECT_ROOT%\venv\Scripts\python.exe" (
    set "PYTHON_EXE=%PROJECT_ROOT%\venv\Scripts\python.exe"
    set "VENV_ACTIVATE=%PROJECT_ROOT%\venv\Scripts\activate.bat"
    echo [INFO] Using project virtual environment: "%PROJECT_ROOT%\venv"
    goto :PYTHON_FOUND
)

if exist "%PROJECT_ROOT%\.venv\Scripts\python.exe" (
    set "PYTHON_EXE=%PROJECT_ROOT%\.venv\Scripts\python.exe"
    set "VENV_ACTIVATE=%PROJECT_ROOT%\.venv\Scripts\activate.bat"
    echo [INFO] Using project virtual environment: "%PROJECT_ROOT%\.venv"
    goto :PYTHON_FOUND
)

if exist "%BACKEND_DIR%\env\Scripts\python.exe" (
    set "PYTHON_EXE=%BACKEND_DIR%\env\Scripts\python.exe"
    set "VENV_ACTIVATE=%BACKEND_DIR%\env\Scripts\activate.bat"
    echo [INFO] Using backend virtual environment: "%BACKEND_DIR%\env"
    goto :PYTHON_FOUND
)

for /f "delims=" %%P in ('where python 2^>nul') do (
    echo %%P | findstr /I "WindowsApps" >nul
    if errorlevel 1 (
        if not defined PYTHON_EXE set "PYTHON_EXE=%%P"
    )
)

if not defined PYTHON_EXE (
    echo [ERROR] Python executable was not found in PATH or project virtualenvs.
    echo Please install Python 3.11+ and ensure it is added to PATH.
    echo.
    if "%NO_PAUSE%"=="0" pause
    exit /b 1
)
echo [INFO] Using system Python: "%PYTHON_EXE%"

:PYTHON_FOUND
echo [INFO] Verifying backend dependencies...
"%PYTHON_EXE%" -c "import sys, uvicorn; sys.path.insert(0, r'%BACKEND_DIR%'); from app.main import app" >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Backend Python dependencies are missing or broken.
    echo Run the following commands to install them:
    echo   cd /d "%BACKEND_DIR%"
    echo   "%PYTHON_EXE%" -m pip install -r requirements.txt
    echo.
    if "%NO_PAUSE%"=="0" pause
    exit /b 1
)
echo [OK] Backend dependencies verified.

:: -----------------------------------------------------------------------------
:: 3. Verify Node.js, npm, and Frontend Dependencies
:: -----------------------------------------------------------------------------
where node >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Node.js is not installed or not found in PATH.
    echo Please install Node.js 18+ from https://nodejs.org/
    echo.
    if "%NO_PAUSE%"=="0" pause
    exit /b 1
)

where npm.cmd >nul 2>&1
if errorlevel 1 (
    echo [ERROR] npm.cmd is not installed or not found in PATH.
    echo.
    if "%NO_PAUSE%"=="0" pause
    exit /b 1
)

if not exist "%FRONTEND_DIR%\node_modules" (
    echo [ERROR] Frontend dependencies are not installed ^(node_modules missing^).
    echo Run the following commands first:
    echo   cd /d "%FRONTEND_DIR%"
    echo   npm install
    echo.
    if "%NO_PAUSE%"=="0" pause
    exit /b 1
)
echo [OK] Frontend dependencies verified.
echo.

:: -----------------------------------------------------------------------------
:: 4. Launch Backend & Frontend Safely via PowerShell (with PID Tracking)
:: -----------------------------------------------------------------------------
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference = 'Stop';" ^
  "$root = '%PROJECT_ROOT%';" ^
  "$backendDir = '%BACKEND_DIR%';" ^
  "$frontendDir = '%FRONTEND_DIR%';" ^
  "$pythonExe = '%PYTHON_EXE%';" ^
  "$venvActivate = '%VENV_ACTIVATE%';" ^
  "$pidFile = '%PID_FILE%';" ^
  "" ^
  "function Test-PortOpen([int]$port) {" ^
  "  try { $c = New-Object System.Net.Sockets.TcpClient; $ar = $c.BeginConnect('127.0.0.1', $port, $null, $null); $ok = $ar.AsyncWaitHandle.WaitOne(400); if ($ok -and $c.Connected) { $c.EndConnect($ar); $c.Close(); return $true }; $c.Close() } catch {};" ^
  "  return $false;" ^
  "}" ^
  "function Test-HttpOk([string]$url) {" ^
  "  try { $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 2; return ($r.StatusCode -eq 200) } catch { return $false }" ^
  "}" ^
  "" ^
  "$pids = @{ project_root = $root; backend_dir = $backendDir; frontend_dir = $frontendDir; backend_cmd_pid = $null; frontend_cmd_pid = $null };" ^
  "if (Test-Path $pidFile) { try { $prev = Get-Content $pidFile -Raw | ConvertFrom-Json; $pids.backend_cmd_pid = $prev.backend_cmd_pid; $pids.frontend_cmd_pid = $prev.frontend_cmd_pid } catch {} }" ^
  "" ^
  "$needBackend = $true;" ^
  "if (Test-PortOpen 8000) {" ^
  "  if (Test-HttpOk 'http://127.0.0.1:8000/api/v1/health') {" ^
  "    Write-Host '[INFO] Backend is already running on http://127.0.0.1:8000. Skipping duplicate launch.' -ForegroundColor Cyan;" ^
  "    $needBackend = $false;" ^
  "  } else {" ^
  "    Write-Host '[ERROR] Port 8000 is already occupied by another process.' -ForegroundColor Red;" ^
  "    Write-Host 'Close the conflicting process or run end.bat before starting.' -ForegroundColor Yellow;" ^
  "    exit 2;" ^
  "  }" ^
  "}" ^
  "" ^
  "$needFrontend = $true;" ^
  "if (Test-PortOpen 5173) {" ^
  "  if (Test-HttpOk 'http://127.0.0.1:5173/') {" ^
  "    Write-Host '[INFO] Frontend is already running on http://127.0.0.1:5173. Skipping duplicate launch.' -ForegroundColor Cyan;" ^
  "    $needFrontend = $false;" ^
  "  } else {" ^
  "    Write-Host '[ERROR] Port 5173 is already occupied by another process.' -ForegroundColor Red;" ^
  "    Write-Host 'Close the conflicting process or run end.bat before starting.' -ForegroundColor Yellow;" ^
  "    exit 3;" ^
  "  }" ^
  "}" ^
  "" ^
  "if ($needBackend) {" ^
  "  Write-Host '[STARTING] Launching CyberShield AI Backend (http://127.0.0.1:8000)...';" ^
  "  $bBanner = 'title CyberShield AI - Backend (Port 8000) & echo ======================================================== & echo   CYBERSHIELD AI BACKEND SERVER [127.0.0.1:8000] & echo   API Docs: http://127.0.0.1:8000/docs & echo ========================================================';" ^
  "  $q = [char]34;" ^
  "  if ($venvActivate -ne '') {" ^
  "    $bCmd = $bBanner + ' & call ' + $q + $venvActivate + $q + ' & python -m uvicorn app.main:app --app-dir ' + $q + $backendDir + $q + ' --host 127.0.0.1 --port 8000 --reload';" ^
  "  } else {" ^
  "    $bCmd = $bBanner + ' & ' + $q + $pythonExe + $q + ' -m uvicorn app.main:app --app-dir ' + $q + $backendDir + $q + ' --host 127.0.0.1 --port 8000 --reload';" ^
  "  }" ^
  "  $bProc = Start-Process -FilePath 'cmd.exe' -WorkingDirectory $backendDir -ArgumentList @('/k', $bCmd) -WindowStyle Normal -PassThru;" ^
  "  $pids.backend_cmd_pid = $bProc.Id;" ^
  "}" ^
  "" ^
  "if ($needFrontend) {" ^
  "  Write-Host '[STARTING] Launching CyberShield AI Frontend (http://127.0.0.1:5173)...';" ^
  "  $fBanner = 'title CyberShield AI - Frontend (Port 5173) & echo ======================================================== & echo   CYBERSHIELD AI FRONTEND SERVER [127.0.0.1:5173] & echo   App URL: http://127.0.0.1:5173 & echo ========================================================';" ^
  "  $fCmd = $fBanner + ' & npm.cmd run dev -- --host 127.0.0.1 --port 5173';" ^
  "  $fProc = Start-Process -FilePath 'cmd.exe' -WorkingDirectory $frontendDir -ArgumentList @('/k', $fCmd) -WindowStyle Normal -PassThru;" ^
  "  $pids.frontend_cmd_pid = $fProc.Id;" ^
  "}" ^
  "" ^
  "$pids | ConvertTo-Json | Set-Content -Path $pidFile -Encoding ASCII;" ^
  "" ^
  "Write-Host '[INFO] Waiting for Backend and Frontend to become ready...';" ^
  "$backendReady = $false; $frontendReady = $false;" ^
  "for ($i = 0; $i -lt 25; $i++) {" ^
  "  if (-not $backendReady) { $backendReady = Test-HttpOk 'http://127.0.0.1:8000/api/v1/health' }" ^
  "  if (-not $frontendReady) { $frontendReady = Test-HttpOk 'http://127.0.0.1:5173/' }" ^
  "  if ($backendReady -and $frontendReady) { break }" ^
  "  Start-Sleep -Milliseconds 800;" ^
  "}" ^
  "" ^
  "if (-not $backendReady) {" ^
  "  Write-Host '[ERROR] Backend did not respond on http://127.0.0.1:8000/api/v1/health. Check the Backend terminal window.' -ForegroundColor Red;" ^
  "  exit 4;" ^
  "}" ^
  "if (-not $frontendReady) {" ^
  "  Write-Host '[ERROR] Frontend did not respond on http://127.0.0.1:5173/. Check the Frontend terminal window.' -ForegroundColor Red;" ^
  "  exit 5;" ^
  "}" ^
  "Write-Host '[SUCCESS] Both CyberShield AI servers are live!' -ForegroundColor Green;"

if errorlevel 1 (
    echo.
    echo [FAILED] CyberShield AI failed to start cleanly.
    if "%NO_PAUSE%"=="0" pause
    exit /b 1
)

if "%NO_BROWSER%"=="0" (
    echo [INFO] Opening CyberShield AI in your default browser...
    start "" "http://127.0.0.1:5173"
)

echo.
echo ===============================================================================
echo                       CYBERSHIELD AI IS RUNNING
echo ===============================================================================
echo   - Frontend URL : http://127.0.0.1:5173
echo   - Backend URL  : http://127.0.0.1:8000
echo   - API Docs URL : http://127.0.0.1:8000/docs
echo   - ReDoc URL    : http://127.0.0.1:8000/redoc
echo.
echo   Keep both server windows open while using the application.
echo   Double-click end.bat to safely stop both servers.
echo ===============================================================================
echo.
if "%NO_PAUSE%"=="0" pause
exit /b 0