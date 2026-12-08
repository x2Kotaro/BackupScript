@echo off

set "TARGET=%~1"
if "%TARGET%"=="" set /p TARGET=Executor autoexec folder:
if not exist "%TARGET%" (
  echo [dex-mcp] folder not found: %TARGET%
  pause
  exit /b 1
)
copy /y "%~dp0..\autoexec_dexbridge.lua" "%TARGET%\autoexec_dexbridge.lua" >nul
echo [dex-mcp] installed %TARGET%\autoexec_dexbridge.lua
timeout /t 3 >nul
