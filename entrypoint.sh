#!/bin/bash
set -e

if [ -z "$TIDBYT_DEVICE_ID" ] || [ -z "$TIDBYT_API_TOKEN" ]; then
  echo "ERROR: TIDBYT_DEVICE_ID and TIDBYT_API_TOKEN must be set"
  exit 1
fi

INTERVAL="${REFRESH_INTERVAL:-60}"

echo "Starting GitHub Status for Tidbyt (every ${INTERVAL}s)"

while true; do
  echo "[$(date)] Rendering..."
  if pixlet render github_status.star; then
    echo "[$(date)] Pushing to device ${TIDBYT_DEVICE_ID}..."
    pixlet push --api-token "$TIDBYT_API_TOKEN" "$TIDBYT_DEVICE_ID" github_status.webp && \
      echo "[$(date)] Push successful" || \
      echo "[$(date)] Push failed"
  else
    echo "[$(date)] Render failed"
  fi
  sleep "$INTERVAL"
done
