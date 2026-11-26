@echo off
REM Drops and recreates the database with the SAMPLE dataset (stop the backend first)
cd backend
call .venv\Scripts\activate.bat
python -m app.seed
