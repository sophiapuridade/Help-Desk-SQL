@echo off
cd /d "%~dp0"
where py >nul 2>nul
if %errorlevel%==0 (py app\server.py --abrir) else (python app\server.py --abrir)
pause
