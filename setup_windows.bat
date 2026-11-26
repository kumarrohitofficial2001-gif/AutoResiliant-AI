@echo off
REM One-time setup for Windows (run from the autoresilient-ai folder)
echo === Backend: creating virtual environment ===
cd backend
python -m venv .venv || goto :err
call .venv\Scripts\activate.bat
python -m pip install --upgrade pip
pip install -r requirements.txt || goto :err
if not exist .env copy .env.example .env
echo === Seeding SAMPLE demo data ===
python -m app.seed || goto :err
call deactivate
cd ..\frontend
echo === Frontend: installing packages ===
call npm.cmd install || goto :err
cd ..
echo.
echo Setup complete. Now run start_backend.bat and start_frontend.bat (two windows).
goto :eof
:err
echo Setup failed - see the message above.
exit /b 1
