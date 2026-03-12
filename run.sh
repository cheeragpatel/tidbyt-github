#!/bin/bash
set -e

APP_FILE="github_status.star"
OUTPUT_FILE="github_status.webp"
DEVICE_ID=""
API_TOKEN=""
SERVE=0
LOOP_SECONDS=""

usage() {
  cat <<'EOF'
Usage: ./run.sh [options]

Render and preview or push the Tidbyt GitHub Status app.

Options:
  -d, --device-id DEVICE_ID  Tidbyt device ID
  -t, --api-token TOKEN      Tidbyt API token
  -s, --serve                Run pixlet local preview instead of pushing
      --loop SECONDS         Continuously render and push every N seconds
  -h, --help                 Show this help message

Environment fallback:
  TIDBYT_DEVICE_ID           Used when --device-id is not provided
  TIDBYT_API_TOKEN           Used when --api-token is not provided

Examples:
  ./run.sh --serve
  ./run.sh --device-id abc123 --api-token secret
  ./run.sh --loop 60
EOF
}

require_value() {
  local flag="$1"
  local value="${2-}"

  if [[ -z "$value" || "$value" == -* ]]; then
    echo "Error: $flag requires a value." >&2
    usage >&2
    exit 1
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--device-id)
      require_value "$1" "${2-}"
      DEVICE_ID="$2"
      shift 2
      ;;
    -t|--api-token)
      require_value "$1" "${2-}"
      API_TOKEN="$2"
      shift 2
      ;;
    -s|--serve)
      SERVE=1
      shift
      ;;
    --loop)
      require_value "$1" "${2-}"
      LOOP_SECONDS="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ -n "$LOOP_SECONDS" ]] && ! [[ "$LOOP_SECONDS" =~ ^([1-9][0-9]*([.][0-9]+)?|0\.[0-9]*[1-9][0-9]*)$ ]]; then
  echo "Error: --loop requires a positive number of seconds." >&2
  exit 1
fi

if ! command -v pixlet >/dev/null 2>&1; then
  echo "Error: pixlet is not installed." >&2
  echo "Install it from https://tidbyt.dev/docs/installing-pixlet or with Homebrew:" >&2
  echo "  brew install tidbyt/tidbyt/pixlet" >&2
  exit 1
fi

if [[ "$SERVE" -eq 1 ]]; then
  if [[ -n "$LOOP_SECONDS" ]]; then
    echo "Warning: --loop is ignored when using --serve." >&2
  fi
  exec pixlet serve "$APP_FILE"
fi

render_and_push() {
  local effective_device_id="${DEVICE_ID:-${TIDBYT_DEVICE_ID:-}}"
  local effective_api_token="${API_TOKEN:-${TIDBYT_API_TOKEN:-}}"

  pixlet render "$APP_FILE"

  if [[ -z "$effective_device_id" || -z "$effective_api_token" ]]; then
    echo "Error: Missing Tidbyt device credentials." >&2
    echo "Provide --device-id and --api-token, or set TIDBYT_DEVICE_ID and TIDBYT_API_TOKEN." >&2
    exit 1
  fi

  pixlet push --api-token "$effective_api_token" "$effective_device_id" "$OUTPUT_FILE"
}

if [[ -n "$LOOP_SECONDS" ]]; then
  echo "Rendering and pushing every $LOOP_SECONDS seconds. Press Ctrl+C to stop."
  while true; do
    render_and_push
    echo "Sleeping for $LOOP_SECONDS seconds..."
    sleep "$LOOP_SECONDS"
  done
else
  render_and_push
fi
