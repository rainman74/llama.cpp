@echo off
setlocal DisableDelayedExpansion

:INIT
cd /d "%~dp0"
if not exist "output" md "output"

set "OUTPUT=%~1"
if "%OUTPUT%"=="" set "OUTPUT=output\%~n0.txt"

:MAIN
echo %~nx0 -^> "%OUTPUT%"
echo.

(
  echo [RAM usage]
  powershell -NoProfile -Command "$p = Get-Process llama-server -ErrorAction SilentlyContinue; if ($p) { foreach ($x in $p) { Write-Output ('  PID ' + $x.Id + ' uses ' + [math]::Round($x.WorkingSet64 / 1GB, 2) + ' GB physical RAM') } } else { Write-Output '  llama-server is not running.' }"
  echo.
  echo [VRAM]
  nvidia-smi --query-gpu=memory.total,memory.used,memory.free --format=csv,noheader,nounits
  echo.
  echo [Compute processes]
  nvidia-smi pmon -c 1
) > "%OUTPUT%" 2>&1

type "%OUTPUT%"

echo.
echo Done (exit code %errorlevel%): "%OUTPUT%"

:END
endlocal