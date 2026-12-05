@echo off
setlocal DisableDelayedExpansion

:INIT
cd /d "%~dp0"
if not exist "output" md "output"

set "PORT=%~1"
if "%PORT%"=="" (
    set "PORT=9931"
)

set "OUTPUT=%~2"
if "%OUTPUT%"=="" set "OUTPUT=output\%~n0.txt"

:MAIN
echo %~nx0 -^> port 9931 -^> "%OUTPUT%"
echo.
set "KILLED=0"

(
  echo [Stop llama-server on port %PORT%]
  for /f "tokens=2 delims=," %%A in ('tasklist /fi "imagename eq llama-server.exe" /fo csv /nh 2^>nul') do (
    echo   PID %%~A stopping ...
    taskkill /f /pid %%~A >nul 2>&1
    if errorlevel 1 (
      echo     access denied - run this script as administrator
    ) else (
      echo     stopped
      set /a KILLED+=1
    )
  )
  echo.
  echo [Port check]
  netstat -ano | findstr /c:":%PORT% " | findstr /c:"0.0.0.0:0"
  echo.
  echo [GPU memory now]
  nvidia-smi --query-gpu=memory.used,memory.free --format=csv,noheader
) > "%OUTPUT%" 2>&1

type "%OUTPUT%"

echo.
echo Done (exit code %errorlevel%): "%OUTPUT%"

:END
endlocal