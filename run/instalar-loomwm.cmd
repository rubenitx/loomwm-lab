@echo off
chcp 65001 >nul
echo.
echo   loomwm 0.3.0
echo.
set "SRC=%~dp0"
set "TMPD=%TEMP%\loomwm-nuevo"
if exist "%TMPD%" rmdir /s /q "%TMPD%"
mkdir "%TMPD%"
for %%f in (loomwm.exe loomc.exe install.ps1 ajustes.ps1) do copy /y "%SRC%%%f" "%TMPD%" >nul
if not exist "%APPDATA%\loomwm" mkdir "%APPDATA%\loomwm"
if not exist "%APPDATA%\loomwm\settings.toml" copy /y "%SRC%settings.toml" "%APPDATA%\loomwm\settings.toml" >nul
powershell -NoProfile -ExecutionPolicy Bypass -File "%TMPD%\ajustes.ps1"
powershell -NoProfile -ExecutionPolicy Bypass -File "%TMPD%\install.ps1" -From "%TMPD%"
if errorlevel 1 (
  echo.
  echo   Algo ha fallado: haz una captura de esta ventana.
  pause
  exit /b 1
)
echo.
echo   Listo. La bienvenida nueva esta en Ajustes, General, Ver otra vez.
echo   Para quitarlo del todo: desinstalar-loomwm.cmd
ping -n 7 127.0.0.1 >nul
