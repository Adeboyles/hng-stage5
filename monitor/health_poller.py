#!/usr/bin/env python3

import json
import os
import time
import requests
from datetime import datetime, timezone

ENVS_DIR = "/opt/devops-sandbox/envs"
LOGS_DIR = "/opt/devops-sandbox/logs"
INTERVAL = 30
FAILURE_THRESHOLD = 3

failure_counts = {}

def get_active_envs():
    envs = []
    for f in os.listdir(ENVS_DIR):
        if f.endswith(".json"):
            try:
                with open(os.path.join(ENVS_DIR, f)) as fp:
                    envs.append(json.load(fp))
            except Exception:
                pass
    return envs

def check_health(env):
    env_id = env["id"]
    port = env["port"]
    url = f"http://localhost:{port}/health"
    timestamp = datetime.now(timezone.utc).isoformat()

    try:
        start = time.time()
        resp = requests.get(url, timeout=5)
        latency = round((time.time() - start) * 1000, 2)
        status = resp.status_code
    except Exception:
        latency = 0
        status = 0

    log_line = f"{timestamp} | status={status} | latency={latency}ms\n"
    log_dir = os.path.join(LOGS_DIR, env_id)
    os.makedirs(log_dir, exist_ok=True)

    with open(os.path.join(log_dir, "health.log"), "a") as f:
        f.write(log_line)

    if status != 200:
        failure_counts[env_id] = failure_counts.get(env_id, 0) + 1
        if failure_counts[env_id] >= FAILURE_THRESHOLD:
            print(f"[WARNING] {env_id} is DEGRADED after {failure_counts[env_id]} failures!")
            update_status(env_id, "degraded")
    else:
        failure_counts[env_id] = 0
        if env.get("status") == "degraded":
            update_status(env_id, "running")

def update_status(env_id, status):
    state_file = os.path.join(ENVS_DIR, f"{env_id}.json")
    if not os.path.exists(state_file):
        return
    try:
        with open(state_file) as f:
            data = json.load(f)
        data["status"] = status
        tmp = state_file + ".tmp"
        with open(tmp, "w") as f:
            json.dump(data, f, indent=2)
        os.rename(tmp, state_file)
    except Exception as e:
        print(f"[ERROR] Could not update status: {e}")

def main():
    print("[*] Health poller started")
    while True:
        envs = get_active_envs()
        for env in envs:
            check_health(env)
        time.sleep(INTERVAL)

if __name__ == "__main__":
    main()
