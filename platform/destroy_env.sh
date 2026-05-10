#!/bin/bash

ENV_ID=$1

if [ -z "$ENV_ID" ]; then
    echo "[✗] Usage: destroy_env.sh <env_id>"
    exit 1
fi

STATE_FILE="/opt/devops-sandbox/envs/${ENV_ID}.json"

if [ ! -f "$STATE_FILE" ]; then
    echo "[✗] Environment $ENV_ID not found"
    exit 1
fi

echo "[*] Destroying environment: $ENV_ID"

LOG_PID=$(jq -r '.log_pid' "$STATE_FILE" 2>/dev/null)
if [ -n "$LOG_PID" ] && [ "$LOG_PID" != "null" ]; then
    kill "$LOG_PID" 2>/dev/null
    echo "    [✓] Log shipping stopped"
fi

docker stop "$ENV_ID" 2>/dev/null
docker rm "$ENV_ID" 2>/dev/null
echo "    [✓] Container removed"

docker network rm "$ENV_ID" 2>/dev/null
echo "    [✓] Network removed"

rm -f "/opt/devops-sandbox/nginx/conf.d/${ENV_ID}.conf"
docker kill -s HUP sandbox-nginx 2>/dev/null
echo "    [✓] Nginx config removed"

ARCHIVE_DIR="/opt/devops-sandbox/logs/archived/${ENV_ID}"
mkdir -p "$ARCHIVE_DIR"
cp -r "/opt/devops-sandbox/logs/${ENV_ID}/." "$ARCHIVE_DIR/" 2>/dev/null
rm -rf "/opt/devops-sandbox/logs/${ENV_ID}"
echo "    [✓] Logs archived"

rm -f "$STATE_FILE"
echo ""
echo "[✓] Environment $ENV_ID destroyed!"
