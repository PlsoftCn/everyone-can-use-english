@echo off
chcp 65001 >nul
setlocal EnableExtensions
title Enjoy 源码版启动器

rem 切换到本脚本所在目录（源码根目录）
cd /d "%~dp0"

echo ============================================================
echo   Enjoy 源码版启动器
echo   目录: %~dp0
echo ============================================================
echo.

rem ---- 定位 Node.js：优先 PATH，其次常见安装目录 ----
set "NODE_EXE=node"
where node >nul 2>nul
if errorlevel 1 (
  if exist "C:\Program Files\nodejs\node.exe" (
    set "NODE_EXE=C:\Program Files\nodejs\node.exe"
  ) else if exist "%LOCALAPPDATA%\Programs\nodejs\node.exe" (
    set "NODE_EXE=%LOCALAPPDATA%\Programs\nodejs\node.exe"
  ) else (
    echo [错误] 未找到 Node.js。请先安装 Node.js 20 或更高版本（推荐 22/24 LTS）：
    echo        https://nodejs.org/
    echo.
    pause
    exit /b 1
  )
)

echo [信息] 使用 Node:
"%NODE_EXE%" -v
echo.

rem ---- 下载镜像加速（依赖已安装时基本不联网）----
set "YARN_NPM_REGISTRY_SERVER=https://registry.npmmirror.com"
set "ELECTRON_MIRROR=https://npmmirror.com/mirrors/electron/"
set "ELECTRON_BUILDER_BINARIES_MIRROR=https://npmmirror.com/mirrors/electron-builder-binaries/"

echo [启动] 正在构建并启动 Enjoy，首次约 1-3 分钟，请耐心等待...
echo [提示] 运行期间请勿关闭本黑色控制台窗口；关闭 Enjoy 窗口即停止。
echo.

"%NODE_EXE%" ".yarn\releases\yarn-4.6.0.cjs" enjoy:start

set "RC=%ERRORLEVEL%"
echo.
if not "%RC%"=="0" (
  echo [失败] 启动异常退出，退出码 %RC%。请把本窗口中的报错日志截图或复制给助手。
) else (
  echo [完成] Enjoy 已正常退出。
)
echo.
pause
