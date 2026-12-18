@echo off
setlocal enabledelayedexpansion

title CyberShield AI - Safe Shutdown

set "NO_PAUSE=0"
for %%A in (%*) do (
    if /I "%%~A"=="--no-pause" set "NO_PAUSE=1"
)

echo ===============================================================================
echo                  CYBERSHIELD AI - SAFE SHUTDOWN
echo ===============================================================================
echo.

set "PROJECT_ROOT=%~dp0"
if "%PROJECT_ROOT:~-1%"=="\" set "PROJECT_ROOT=%PROJECT_ROOT:~0,-1%"

set "BACKEND_DIR=%PROJECT_ROOT%\backend"
set "FRONTEND_DIR=%PROJECT_ROOT%\frontend"
set "PID_FILE=%PROJECT_ROOT%\.cybershield_pids.json"

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference = 'SilentlyContinue';" ^
  "$root = '%PROJECT_ROOT%';" ^
  "$backendDir = '%BACKEND_DIR%';" ^
  "$frontendDir = '%FRONTEND_DIR%';" ^
  "$pidFile = '%PID_FILE%';" ^
  "$stoppedCount = 0;" ^
  "$killedPids = New-Object 'System.Collections.Generic.HashSet[int]';" ^
  "" ^
  "function Stop-TreeSafely([int]$targetPid, [string]$label) {" ^
  "  if ($targetPid -le 4 -or $killedPids.Contains($targetPid)) { return }" ^
  "  $proc = Get-Process -Id $targetPid;" ^
  "  if ($null -eq $proc) { return }" ^
  "  Write-Host \"[STOPPING] $label (PID $targetPid)...\";" ^
  "  & taskkill.exe /PID $targetPid /T /F | Out-Null;" ^
  "  [void]$killedPids.Add($targetPid);" ^
  "  $script:stoppedCount++;" ^
  "}" ^
  "" ^
  "if (Test-Path $pidFile) {" ^
  "  try {" ^
  "    $data = Get-Content $pidFile -Raw | ConvertFrom-Json;" ^
  "    if ($data.backend_cmd_pid) { Stop-TreeSafely ([int]$data.backend_cmd_pid) 'Backend launcher tree' }" ^
  "    if ($data.frontend_cmd_pid) { Stop-TreeSafely ([int]$data.frontend_cmd_pid) 'Frontend launcher tree' }" ^
  "  } catch {" ^
  "    Write-Host '[WARN] Could not parse PID file cleanly; checking project listeners on ports 8000 and 5173.' -ForegroundColor Yellow;" ^
  "  }" ^
  "} else {" ^
  "  Write-Host '[INFO] No PID tracking file found. Checking project-owned listeners on ports 8000 and 5173...';" ^
  "}" ^
  "" ^
  "Start-Sleep -Milliseconds 500;" ^
  "" ^
  "$netLines = netstat -ano | Select-String '127\.0\.0\.1:(8000|5173)\s+.*LISTENING';" ^
  "foreach ($line in $netLines) {" ^
  "  $parts = ($line.ToString().Trim() -split '\s+');" ^
  "  if ($parts.Length -ge 5 -and ($parts[-1] -match '^\d+$')) {" ^
  "    $lPid = [int]$parts[-1];" ^
  "    if ($lPid -gt 4 -and -not $killedPids.Contains($lPid)) {" ^
  "      $cim = Get-CimInstance Win32_Process -Filter \"ProcessId = $lPid\";" ^
  "      if ($cim -and $cim.CommandLine) {" ^
  "        $cmdLine = $cim.CommandLine;" ^
  "        $isProjectProc = ($cmdLine -like \"*$root*\");" ^
  "        if ($isProjectProc) {" ^
  "          Stop-TreeSafely $lPid (\"Project listener $($cim.Name)\");" ^
  "        } else {" ^
  "          Write-Host \"[SKIP] Port listener PID $lPid ($($cim.Name)) does not belong to CyberShield AI.\" -ForegroundColor Yellow;" ^
  "        }" ^
  "      }" ^
  "    }" ^
  "  }" ^
  "}" ^
  "" ^
  "if (Test-Path $pidFile) {" ^
  "  Remove-Item -Path $pidFile -Force;" ^
  "  Write-Host '[OK] Removed temporary PID tracking file.';" ^
  "}" ^
  "" ^
  "$stillListening = @();" ^
  "for ($w = 0; $w -lt 6; $w++) {" ^
  "  $stillListening = @(netstat -ano | Select-String '127\.0\.0\.1:(8000|5173)\s+.*LISTENING');" ^
  "  if ($stillListening.Count -eq 0) { break }" ^
  "  Start-Sleep -Milliseconds 400;" ^
  "}" ^
  "" ^
  "if ($stoppedCount -eq 0 -and $stillListening.Count -eq 0) {" ^
  "  Write-Host '[INFO] No active CyberShield AI servers were running.' -ForegroundColor Cyan;" ^
  "} elseif ($stillListening.Count -eq 0) {" ^
  "  Write-Host '[OK] CyberShield AI Backend and Frontend stopped cleanly. Ports 8000 and 5173 are free.' -ForegroundColor Green;" ^
  "} else {" ^
  "  Write-Host '[WARN] A non-project process is still listening on port 8000 or 5173.' -ForegroundColor Yellow;" ^
  "}"

echo.
echo ===============================================================================
echo   Shutdown complete. Unrelated Python and Node.js processes were not touched.
echo ===============================================================================
echo.
if "%NO_PAUSE%"=="0" pause
exit /b 0