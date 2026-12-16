#!/usr/bin/env bash
#
# healthcheck.sh - check that my deployed apps are up and responding.
#
# Usage:
#   ./healthcheck.sh                      # check the default apps below
#   ./healthcheck.sh https://example.com  # check any URLs you pass in
#
# Settings (override with environment variables):
#   TIMEOUT=60 RETRIES=3 LOG_FILE=health.log ./healthcheck.sh
#
# Exit code: 0 if every app is up, 1 if any app is down.
# That makes it usable from cron, CI pipelines and other scripts.

set -uo pipefail

# Default apps to check
URLS=(
  "https://www.bsconnect.app/"
  "https://vehiclev2.onrender.com/"
  "https://quizv2-tau.vercel.app/"
)

# Use URLs from the command line instead, if any were given
if [[ $# -gt 0 ]]; then
  URLS=("$@")
fi

TIMEOUT="${TIMEOUT:-60}"    # seconds; Render free tier can take ~50s to wake up
RETRIES="${RETRIES:-2}"     # attempts per URL before marking it DOWN
LOG_FILE="${LOG_FILE:-healthcheck.log}"

# Print a timestamped line to the screen and append it to the log file
log() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a "$LOG_FILE"
}

# Check one URL. Returns 0 if it answered with a 2xx or 3xx status, 1 otherwise.
check_url() {
  local url="$1"
  local attempt code time

  for (( attempt = 1; attempt <= RETRIES; attempt++ )); do
    # -s: silent, -o /dev/null: discard the page body,
    # -w: print only the HTTP status code and total time taken
    read -r code time < <(curl -s -o /dev/null \
                               -w "%{http_code} %{time_total}" \
                               --max-time "$TIMEOUT" "$url" || true)

    if [[ "$code" =~ ^[23] ]]; then
      log "UP    $url  status=$code  time=${time}s"
      return 0
    fi

    log "RETRY $url  attempt=$attempt/$RETRIES  status=${code:-none}"
    sleep 5
  done

  log "DOWN  $url  (no healthy response after $RETRIES attempts)"
  return 1
}

# Make sure curl is installed before doing anything
if ! command -v curl >/dev/null 2>&1; then
  echo "Error: curl is not installed." >&2
  exit 2
fi

log "Starting health check for ${#URLS[@]} app(s)"

failed=0
for url in "${URLS[@]}"; do
  if ! check_url "$url"; then
    failed=$(( failed + 1 ))
  fi
done

if (( failed > 0 )); then
  log "RESULT: $failed of ${#URLS[@]} app(s) DOWN"
  exit 1
fi

log "RESULT: all ${#URLS[@]} app(s) UP"
exit 0
