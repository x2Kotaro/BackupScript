@echo off
REM Copies autoexec_dexbridge.lua into your executor's autoexec folder so DexBridge
REM reconnects by itself after inject / crash / teleport.
REM Usage: install-autoexec.cmd "C:\path\to\Executor\autoexec"   (or run it and paste the path)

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
