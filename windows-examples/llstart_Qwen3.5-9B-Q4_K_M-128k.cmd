@echo off
setlocal DisableDelayedExpansion

:INIT
cd /d "%~dp0"
if not exist "output" md "output"

set "KV=%~1"
if "%KV%"=="" (
    set "KV=q4_0"
)

set "CTX=%~2"
if "%CTX%"=="" (
    set "CTX=131072"
)

set "SYSPROMPT=Antworte immer auf Deutsch."

set "OUTPUT=%~3"
if "%OUTPUT%"=="" set "OUTPUT=output\%~n0.log"

:MAIN
echo %~nx0 -^> "%OUTPUT%"
echo.

llama-cli.exe ^
  -m "models\Qwen3.5-9B-Q4_K_M.gguf" ^
  --mmproj "models\mmproj-Qwen3.5-F16.gguf" ^
  --image-min-tokens 1024 ^
  --spec-type none ^
  --spec-draft-n-max 0 ^
  --n-gpu-layers-draft 99 ^
  --ctx-size %CTX% ^
  -lv 3 ^
  -b 2048 ^
  -ub 256 ^
  --jinja ^
  --cache-type-k %KV% ^
  --cache-type-v %KV% ^
  --flash-attn on ^
  --kv-offload ^
  -lm none ^
  --no-reasoning-preserve ^
  --reasoning-budget 2048 ^
  --reasoning auto ^
  --temp 1.0 ^
  --top-p 0.95 ^
  --top-k 20 ^
  --min-p 0.0 ^
  -sys "%SYSPROMPT%" ^
  --no-warmup ^
  --no-show-timings ^
  --log-file "%OUTPUT%"

echo.
echo Done (exit code %errorlevel%): "%OUTPUT%"

:END
endlocal
