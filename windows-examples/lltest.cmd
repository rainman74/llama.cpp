@echo off
setlocal DisableDelayedExpansion

:INIT
cd /d "%~dp0"
if not exist "output" md "output"

set "QUESTION=%~1"
if "%QUESTION%"=="" (
    set "QUESTION=What is 1+1?"
)

set "PORT=9931"
set "ALIAS=llama-home"

set "OUTPUT=%~2"
if "%OUTPUT%"=="" set "OUTPUT=output\%~n0.txt"

:MAIN
echo %~nx0 -^> port 9931 -^> "%OUTPUT%"
echo.

(
  echo [API smoke test, port %PORT%, model %ALIAS%]
  echo [Question]
  echo   %QUESTION%
  echo.
  curl -s http://localhost:%PORT%/v1/chat/completions -H "content-type: application/json" -d "{\"model\": \"%ALIAS%\", \"messages\": [{\"role\": \"user\", \"content\": \"%QUESTION%\"}], \"n_predict\": 64}" | powershell -NoProfile -Command "$obj = $input | ConvertFrom-Json; if (-not $obj.choices) { Write-Output '  no response - is the server running?'; return }; $c = $obj.choices[0].message.content; $t = $obj.timings.predicted_per_second; Write-Output '[Answer]'; Write-Output ('  ' + $c); if ($t) { Write-Output ('[Speed]'); Write-Output ('  ' + [math]::Round($t,1) + ' t/s') }"
) > "%OUTPUT%" 2>&1

type "%OUTPUT%"

echo.
echo Done (exit code %errorlevel%): "%OUTPUT%"

:END
endlocal