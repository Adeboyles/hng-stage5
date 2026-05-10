from flask import Flask, jsonify
import os
import time

app = Flask(__name__)
START_TIME = time.time()

@app.route("/")
def home():
    return jsonify({
        "message": "Hello from DevOps Sandbox!",
        "env_id": os.environ.get("ENV_ID", "unknown"),
        "env_name": os.environ.get("ENV_NAME", "unknown")
    })

@app.route("/health")
def health():
    return jsonify({
        "status": "ok",
        "env_id": os.environ.get("ENV_ID", "unknown"),
        "uptime": int(time.time() - START_TIME)
    })

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000)
