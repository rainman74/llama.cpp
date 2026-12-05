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
  echo === llama-server.exe --help ===
  llama-server.exe --help
  echo.
  echo === llama-cli.exe --help ===
  llama-cli.exe --help
) > "%OUTPUT%" 2>&1

echo   written: %OUTPUT%

echo.
echo Done (exit code %errorlevel%): "%OUTPUT%"

:END
endlocal