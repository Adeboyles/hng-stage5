#!/bin/bash

NAME=${1:-"myenv"}
TTL=${2:-1800}

ENV_ID="env-$(cat /dev/urandom | tr -dc 'a-z0-9' | head -c 8)"
PORT=$(shuf -i 10000-60000 -n 1)
CREATED_AT=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
STATE_FILE="/opt/devops-sandbox/envs/${ENV_ID}.json"
LOG_DIR="/opt/devops-sandbox/logs/${ENV_ID}"

echo "[*] Creating environment: $ENV_ID (name=$NAME, TTL=${TTL}s)"

mkdir -p "$LOG_DIR"

docker network create "$ENV_ID" 2>/dev/null

docker run -d \
    --name "$ENV_ID" \
    --network "$ENV_ID" \
    --network sandbox-main \
    -p "${PORT}:5000" \
    -e ENV_ID="$ENV_ID" \
    -e ENV_NAME="$NAME" \
    -l "sandbox.env=$ENV_ID" \
    sandbox-app:latest

docker logs -f "$ENV_ID" >> "$LOG_DIR/app.log" 2>&1 &
LOG_PID=$!

cat > /tmp/${ENV_ID}.json << JSONEOF
{
    "id": "$ENV_ID",
    "name": "$NAME",
    "created_at": "$CREATED_AT",
    "ttl": $TTL,
    "port": $PORT,
    "status": "running",
    "log_pid": $LOG_PID
}
JSONEOF

mv /tmp/${ENV_ID}.json "$STATE_FILE"

cat > /opt/devops-sandbox/nginx/conf.d/${ENV_ID}.conf << NGINXEOF
server {
    listen 80;
    server_name ${ENV_ID}.sandbox.local;

    location / {
        proxy_pass http://localhost:${PORT};
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
}
NGINXEOF

docker kill -s HUP sandbox-nginx 2>/dev/null

echo ""
echo "[✓] Environment created!"
echo "    ID:   $ENV_ID"
echo "    Name: $NAME"
echo "    URL:  http://$(curl -s ifconfig.me):${PORT}"
echo "    TTL:  ${TTL} seconds"
echo ""
