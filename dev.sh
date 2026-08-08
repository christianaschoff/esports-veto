#!/bin/bash

# Start the esports-veto dev environment (backend + frontend) in one terminal.
# Backend:  http://localhost:5254   (dotnet run)
# Frontend: http://localhost:4200   (ng serve --proxy-config proxy.conf.json)

set -e

ROOT="$(cd "$(dirname "$0")" && pwd)"

# ANSI colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

BACKEND_PID=""
FRONTEND_PID=""

cleanup() {
    local code=$?
    if [ -n "$FRONTEND_PID" ] && kill -0 "$FRONTEND_PID" 2>/dev/null; then
        echo -e "${YELLOW}Stopping frontend (PID $FRONTEND_PID)...${NC}"
        kill "$FRONTEND_PID" 2>/dev/null || true
    fi
    if [ -n "$BACKEND_PID" ] && kill -0 "$BACKEND_PID" 2>/dev/null; then
        echo -e "${YELLOW}Stopping backend (PID $BACKEND_PID)...${NC}"
        kill "$BACKEND_PID" 2>/dev/null || true
    fi
    wait 2>/dev/null || true
    exit "$code"
}

trap cleanup EXIT INT TERM

# Prerequisites
if ! command -v dotnet &>/dev/null; then
    echo -e "${RED}Error: dotnet is not installed${NC}" >&2
    exit 1
fi
if ! command -v npm &>/dev/null && [ ! -x "$ROOT/frontend/node_modules/.bin/ng" ]; then
    echo -e "${RED}Error: npm is not installed${NC}" >&2
    exit 1
fi
if [ ! -d "$ROOT/frontend/node_modules" ]; then
    echo -e "${RED}Error: frontend dependencies missing. Run: cd frontend && npm install${NC}" >&2
    exit 1
fi

# Optional MongoDB warning
if ! nc -z localhost 27017 2>/dev/null; then
    echo -e "${YELLOW}Warning: no MongoDB detected on localhost:27017. The backend may fail to start.${NC}"
fi

# Start backend
echo -e "${GREEN}Starting backend on http://localhost:5254 ...${NC}"
(
    cd "$ROOT/backend" && exec dotnet run
) 2>&1 | sed 's/^/[backend] /' &
BACKEND_PID=$!

# Start frontend
echo -e "${GREEN}Starting frontend on http://localhost:4200 ...${NC}"
(
    cd "$ROOT/frontend" && exec npm start
) 2>&1 | sed 's/^/[frontend] /' &
FRONTEND_PID=$!

echo -e "${GREEN}Dev environment running. Press Ctrl+C to stop both.${NC}"
echo -e "${GREEN}Frontend: http://localhost:4200  |  Backend: http://localhost:5254${NC}"

wait
