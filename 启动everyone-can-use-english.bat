@echo off
chcp 65001 >nul
setlocal EnableExtensions
title 启动 Everyone Can Use English (Enjoy)

set "SRC=%~dp0"
set "INSTALLER=%SRC%便携版\Enjoy-0.7.9.Setup.exe"
set "EXE1=%LOCALAPPDATA%\Programs\Enjoy\Enjoy.exe"
set "EXE2=%ProgramFiles%\Enjoy\Enjoy.exe"
set "EXE3=%ProgramFiles(x86)%\Enjoy\Enjoy.exe"

echo ============================================================
echo   Everyone Can Use English / Enjoy 启动器
echo   源码目录: %SRC%
echo ============================================================
echo.

set "FOUND="
if exist "%EXE1%" set "FOUND=%EXE1%"
if not defined FOUND if exist "%EXE2%" set "FOUND=%EXE2%"
if not defined FOUND if exist "%EXE3%" set "FOUND=%EXE3%"

if defined FOUND (
  echo [1/1] 检测到已安装 Enjoy，正在启动...
  echo       %FOUND%
  start "" "%FOUND%"
  goto :eof
)

echo 未检测到已安装的 Enjoy 桌面应用。
if exist "%INSTALLER%" (
  echo.
  echo 将打开官方离线安装包 v0.7.9（约 347MB）：
  echo   %INSTALLER%
  echo 请在弹出的安装向导中完成安装（可能需要 UAC 确认）。
  echo 安装完成后，再次双击本脚本即可启动 Enjoy。
  echo.
  start "" "%INSTALLER%"
) else (
  echo 未找到离线安装包：
  echo   %INSTALLER%
  echo 请先确认安装包已下载到「便携版」文件夹，或从官方 Release 下载：
  echo   https://github.com/ZuodaoTech/everyone-can-use-english/releases/tag/v0.7.9
  echo.
  explorer "%SRC%"
)
goto :eof