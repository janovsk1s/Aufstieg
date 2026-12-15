@echo off
setlocal
pushd "%~dp0"
chcp 65001 >nul
python.exe -B -X utf8 -m tools.readiness --weeks "output\pdf\FLUX-Weeks"
set "status=%errorlevel%"
popd
if not "%status%"=="0" echo Report unavailable. See tools\readiness\README.md for the command.
pause
exit /b %status%
