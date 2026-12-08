@echo off
cd /d "%~dp0projet_svt"
if not exist .venv\Scripts\activate.bat ( python -m venv .venv )
call .venv\Scripts\activate.bat
python -m pip install -r requirements.txt
start "" http://127.0.0.1:8010/app/
python -m uvicorn api_svt:app --port 8010
pause
