# DevOps Sandbox Platform

A self-service platform for spinning up isolated temporary environments, deploying apps, simulating outages, and monitoring health — all on a single Linux VM.

## Architecture
Internet
↓
Nginx (port 80)
↓
Dynamic routing per environment
↓
┌─────────────────────────────────────┐
│         Docker Containers           │
│  env-abc123  env-def456  env-ghi789 │
│  port:10234  port:20345  port:30456 │
└─────────────────────────────────────┘
↑              ↑
Health Poller   Cleanup Daemon
(every 30s)     (every 60s)
↑
API (port 5000)

## Prerequisites

- Ubuntu 24.04 LTS
- Docker
- Python 3
- jq
- make

## Quick Start

```bash
git clone https://github.com/Adeboyles/hng-stage5.git
cd devops-sandbox
docker build -t sandbox-app:latest platform/app/
docker network create sandbox-main
docker run -d --name sandbox-nginx --network sandbox-main -p 80:80 \
  -v $(pwd)/nginx/nginx.conf:/etc/nginx/nginx.conf:ro \
  -v $(pwd)/nginx/conf.d:/etc/nginx/conf.d \
  nginx:latest
make up
make create
```

## Makefile Commands

| Command | Description |
|---|---|
| `make up` | Start Nginx, API, health poller, cleanup daemon |
| `make down` | Stop everything and destroy all envs |
| `make create` | Create a new environment |
| `make destroy ENV=env-abc123` | Destroy specific environment |
| `make logs ENV=env-abc123` | Tail environment logs |
| `make health` | Show all environment health statuses |
| `make simulate ENV=env-abc123 MODE=crash` | Simulate outage |
| `make clean` | Wipe all state, logs, archives |

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| POST | /envs | Create environment |
| GET | /envs | List active environments |
| DELETE | /envs/:id | Destroy environment |
| GET | /envs/:id/logs | Last 100 lines of logs |
| GET | /envs/:id/health | Last 10 health checks |
| POST | /envs/:id/outage | Simulate outage |

## Demo Walkthrough

```bash
# 1. Create environment
make create

# 2. List environments
curl http://localhost:5000/envs

# 3. Check health
curl http://localhost:5000/envs/<ENV_ID>/health

# 4. Simulate outage
make simulate ENV=<ENV_ID> MODE=crash

# 5. Check health again - should show degraded
curl http://localhost:5000/envs/<ENV_ID>/health

# 6. Recover
make simulate ENV=<ENV_ID> MODE=recover

# 7. Auto destroy - wait for TTL to expire
# or manually destroy
make destroy ENV=<ENV_ID>
```

## Outage Simulation Modes

| Mode | Description |
|---|---|
| crash | docker kill the container |
| pause | docker pause the container |
| network | disconnect from network |
| recover | restore whatever was broken |
| stress | spike CPU for 30 seconds |

## Known Limitations

- Environments run on random ports between 10000-60000
- All environments run on a single VM
- No persistent storage for environments
- Health poller requires /health endpoint on port 5000
- Cleanup daemon checks every 60 seconds so TTL may be off by up to 60 seconds

## GitHub

https://github.com/Adeboyles/hng-stage5.git

## Server

IP: 54.146.54.86
API: http://54.146.54.86:5000
