@echo off
setlocal DisableDelayedExpansion

:INIT
cd /d "%~dp0"
if not exist "output" md "output"

set "KV=%~1"
if "%KV%"=="" (
    set "KV=q8_0"
)

set "CTX=%~2"
if "%CTX%"=="" (
    set "CTX=32768"
)

set "SYSPROMPT=Antworte immer auf Deutsch."

set "OUTPUT=%~3"
if "%OUTPUT%"=="" set "OUTPUT=output\%~n0.log"

:MAIN
echo %~nx0 -^> "%OUTPUT%"
echo.

llama-cli.exe ^
  -m "models\gemma-4-12b-it-uncensored-Q4_K_S.gguf" ^
  --mmproj "models\mmproj-gemma-4-12B-it-bf16.gguf" ^
  --model-draft "models\mtp-gemma-4-12b-it-uncensored.gguf" ^
  --spec-type draft-mtp ^
  --spec-draft-n-max 3 ^
  --n-gpu-layers-draft 99 ^
  --ctx-size %CTX% ^
  -lv 3 ^
  -b 4096 ^
  -ub 512 ^
  --jinja ^
  --cache-type-k %KV% ^
  --cache-type-v %KV% ^
  --flash-attn on ^
  --kv-offload ^
  -lm none ^
  --no-reasoning-preserve ^
  --reasoning-budget 256 ^
  --reasoning auto ^
  --temp 1.0 ^
  --top-p 0.95 ^
  --top-k 64 ^
  --min-p 0 ^
  -sys "%SYSPROMPT%" ^
  --no-warmup ^
  --no-show-timings ^
  --log-file "%OUTPUT%"

echo.
echo Done (exit code %errorlevel%): "%OUTPUT%"

:END
endlocal
