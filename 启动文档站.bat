@echo off
chcp 65001 >nul
cd /d "%~dp01000-hours"
start "" http://127.0.0.1:5199/enjoy-app/
call corepack yarn docs:dev --host 127.0.0.1 --port 5199
pause