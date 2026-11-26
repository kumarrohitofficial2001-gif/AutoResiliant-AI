#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/backend"
python3 -m venv .venv && source .venv/bin/activate
pip install --upgrade pip && pip install -r requirements.txt
[ -f .env ] || cp .env.example .env
python -m app.seed
deactivate
cd ../frontend && npm install
echo "Setup complete. Run ./start_backend.sh and ./start_frontend.sh in two terminals."
