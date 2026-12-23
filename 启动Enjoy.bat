@echo off
chcp 65001 >nul
cd /d "%~dp0"
echo ============================================
echo   Enjoy (人人都能用英语) - 本机启动模式
echo ============================================
echo   首次启动需要编译，约 1-2 分钟，请看日志窗口
echo ============================================
call corepack yarn workspace enjoy start
pause