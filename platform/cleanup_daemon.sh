#!/bin/bash

LOG_FILE="/opt/devops-sandbox/logs/cleanup.log"
ENVS_DIR="/opt/devops-sandbox/envs"

mkdir -p /opt/devops-sandbox/logs

echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] Cleanup daemon started" >> "$LOG_FILE"

while true; do
    for STATE_FILE in "$ENVS_DIR"/*.json; do
        [ -f "$STATE_FILE" ] || continue

        ENV_ID=$(jq -r '.id' "$STATE_FILE" 2>/dev/null)
        CREATED_AT=$(jq -r '.created_at' "$STATE_FILE" 2>/dev/null)
        TTL=$(jq -r '.ttl' "$STATE_FILE" 2>/dev/null)

        CREATED_TS=$(date -d "$CREATED_AT" +%s 2>/dev/null)
        NOW=$(date +%s)
        EXPIRES_AT=$((CREATED_TS + TTL))

        if [ "$NOW" -gt "$EXPIRES_AT" ]; then
            echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] TTL expired for $ENV_ID — destroying" >> "$LOG_FILE"
            /opt/devops-sandbox/platform/destroy_env.sh "$ENV_ID" >> "$LOG_FILE" 2>&1
            echo "[$(date -u +"%Y-%m-%dT%H:%M:%SZ")] $ENV_ID destroyed" >> "$LOG_FILE"
        fi
    done
    sleep 60
done
