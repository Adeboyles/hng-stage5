#!/bin/bash

ENV_ID=""
MODE=""

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --env) ENV_ID="$2"; shift ;;
        --mode) MODE="$2"; shift ;;
    esac
    shift
done

if [ -z "$ENV_ID" ] || [ -z "$MODE" ]; then
    echo "[✗] Usage: simulate_outage.sh --env <env_id> --mode <crash|pause|network|recover>"
    exit 1
fi

if [[ "$ENV_ID" == "sandbox-nginx" ]] || [[ "$ENV_ID" == *"daemon"* ]]; then
    echo "[✗] Cannot simulate outage on platform containers!"
    exit 1
fi

STATE_FILE="/opt/devops-sandbox/envs/${ENV_ID}.json"
if [ ! -f "$STATE_FILE" ]; then
    echo "[✗] Environment $ENV_ID not found"
    exit 1
fi

echo "[*] Simulating $MODE outage on $ENV_ID"

case $MODE in
    crash)
        docker kill "$ENV_ID"
        echo "[✓] Container killed"
        ;;
    pause)
        docker pause "$ENV_ID"
        echo "[✓] Container paused"
        ;;
    network)
        docker network disconnect sandbox-main "$ENV_ID"
        echo "[✓] Network disconnected"
        ;;
    recover)
        docker start "$ENV_ID" 2>/dev/null
        docker unpause "$ENV_ID" 2>/dev/null
        docker network connect sandbox-main "$ENV_ID" 2>/dev/null
        echo "[✓] Environment recovered"
        ;;
    stress)
        docker exec "$ENV_ID" sh -c "apt-get install -y stress-ng 2>/dev/null; stress-ng --cpu 2 --timeout 30s &"
        echo "[✓] CPU stress started for 30s"
        ;;
    *)
        echo "[✗] Unknown mode: $MODE"
        exit 1
        ;;
esac
