#!/usr/bin/env python3

import json
import os
import subprocess
from flask import Flask, jsonify, request

app = Flask(__name__)

ENVS_DIR = "/opt/devops-sandbox/envs"
LOGS_DIR = "/opt/devops-sandbox/logs"
CREATE_SCRIPT = "/opt/devops-sandbox/platform/create_env.sh"
DESTROY_SCRIPT = "/opt/devops-sandbox/platform/destroy_env.sh"
SIMULATE_SCRIPT = "/opt/devops-sandbox/platform/simulate_outage.sh"


def get_env(env_id):
    path = os.path.join(ENVS_DIR, f"{env_id}.json")
    if not os.path.exists(path):
        return None
    with open(path) as f:
        return json.load(f)


def get_all_envs():
    envs = []
    for f in os.listdir(ENVS_DIR):
        if f.endswith(".json"):
            try:
                with open(os.path.join(ENVS_DIR, f)) as fp:
                    envs.append(json.load(fp))
            except Exception:
                pass
    return envs


@app.route("/envs", methods=["POST"])
def create_env():
    data = request.get_json() or {}
    name = data.get("name", "myenv")
    ttl = str(data.get("ttl", 1800))

    result = subprocess.run(
        [CREATE_SCRIPT, name, ttl],
        capture_output=True, text=True
    )

    if result.returncode != 0:
        return jsonify({"error": result.stderr}), 500

    env_id = None
    for line in result.stdout.split("\n"):
        if "ID:" in line:
            env_id = line.split("ID:")[1].strip()
            break

    env = get_env(env_id) if env_id else None
    return jsonify({
        "message": "Environment created",
        "output": result.stdout,
        "env": env
    }), 201


@app.route("/envs", methods=["GET"])
def list_envs():
    import time
    envs = get_all_envs()
    result = []
    now = int(time.time())
    for env in envs:
        from datetime import datetime
        created = int(datetime.fromisoformat(
            env["created_at"].replace("Z", "+00:00")).timestamp())
        expires = created + env["ttl"]
        ttl_remaining = max(0, expires - now)
        result.append({
            **env,
            "ttl_remaining": ttl_remaining
        })
    return jsonify(result)


@app.route("/envs/<env_id>", methods=["DELETE"])
def destroy_env(env_id):
    if not get_env(env_id):
        return jsonify({"error": "Environment not found"}), 404

    result = subprocess.run(
        [DESTROY_SCRIPT, env_id],
        capture_output=True, text=True
    )
    return jsonify({"message": f"Environment {env_id} destroyed", "output": result.stdout})


@app.route("/envs/<env_id>/logs", methods=["GET"])
def get_logs(env_id):
    log_file = os.path.join(LOGS_DIR, env_id, "app.log")
    if not os.path.exists(log_file):
        return jsonify({"error": "No logs found"}), 404

    with open(log_file) as f:
        lines = f.readlines()

    return jsonify({"env_id": env_id, "logs": lines[-100:]})


@app.route("/envs/<env_id>/health", methods=["GET"])
def get_health(env_id):
    health_file = os.path.join(LOGS_DIR, env_id, "health.log")
    if not os.path.exists(health_file):
        return jsonify({"error": "No health data found"}), 404

    with open(health_file) as f:
        lines = f.readlines()

    return jsonify({"env_id": env_id, "health": lines[-10:]})


@app.route("/envs/<env_id>/outage", methods=["POST"])
def simulate_outage(env_id):
    if not get_env(env_id):
        return jsonify({"error": "Environment not found"}), 404

    data = request.get_json() or {}
    mode = data.get("mode", "crash")

    result = subprocess.run(
        [SIMULATE_SCRIPT, "--env", env_id, "--mode", mode],
        capture_output=True, text=True
    )
    return jsonify({"message": f"Outage simulated", "output": result.stdout})


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)
