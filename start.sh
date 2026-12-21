#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT_DIR"

for command in docker java node npm; do
  if ! command -v "$command" >/dev/null 2>&1; then
    echo "Missing $command. Install it before starting the project." >&2
    exit 1
  fi
done

if ! docker info >/dev/null 2>&1; then
  echo "Docker is not running. Start Docker Desktop and try again." >&2
  exit 1
fi
if [[ ! -f .env ]]; then
  echo "The root .env file is missing. Add POSTGRES_PASSWORD before starting." >&2
  exit 1
fi
if [[ ! -d frontend/node_modules ]]; then
  echo "Frontend dependencies are missing. Run: cd frontend && npm install" >&2
  exit 1
fi

# This is a local development file controlled by the user, not a secret in Git.
set -a
source .env
set +a
if [[ -z "${POSTGRES_PASSWORD:-}" ]]; then
  echo "POSTGRES_PASSWORD is missing from .env." >&2
  exit 1
fi

echo "Starting PostgreSQL..."
docker compose up -d postgres
ready=false
for ((attempt=0; attempt<30; attempt++)); do
  if docker compose exec -T postgres pg_isready -U pos_user -d pos_shop >/dev/null 2>&1; then
    ready=true
    break
  fi
  sleep 2
done
if [[ "$ready" != true ]]; then
  echo "PostgreSQL did not become ready. Check: docker compose logs postgres" >&2
  exit 1
fi

# Give each app its own process group, so Ctrl+C also stops child processes.
set -m
backend_pid=""
frontend_pid=""
cleanup() {
  trap - EXIT INT TERM
  echo "Stopping backend and frontend..."
  for pid in "$backend_pid" "$frontend_pid"; do
    if [[ -n "$pid" ]]; then
      kill -- "-$pid" 2>/dev/null || true
    fi
  done
  wait 2>/dev/null || true
  echo "PostgreSQL remains running. To stop it: docker compose stop postgres"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

echo "Starting backend and frontend. Press Ctrl+C to stop them."
echo "Backend: http://localhost:8080/api/products"
echo "Frontend: see the URL printed by Vite below."
(cd backend && exec ./mvnw spring-boot:run) &
backend_pid=$!
(cd frontend && exec npm run dev) &
frontend_pid=$!

while kill -0 "$backend_pid" 2>/dev/null && kill -0 "$frontend_pid" 2>/dev/null; do
  sleep 2
done
echo "One of the applications stopped. Check the output above for errors." >&2
exit 1
