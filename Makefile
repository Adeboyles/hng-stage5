.PHONY: up down create destroy logs health simulate clean

up:
	@echo "[*] Starting platform..."
	@docker start sandbox-nginx 2>/dev/null || echo "Nginx already running"
	@nohup python3 /opt/devops-sandbox/monitor/health_poller.py >> /opt/devops-sandbox/logs/monitor.log 2>&1 &
	@nohup /opt/devops-sandbox/platform/cleanup_daemon.sh >> /opt/devops-sandbox/logs/cleanup.log 2>&1 &
	@nohup python3 /opt/devops-sandbox/platform/api.py >> /opt/devops-sandbox/logs/api.log 2>&1 &
	@echo "[✓] Platform is up!"
	@echo "    API running at http://localhost:5000"

down:
	@echo "[*] Stopping platform..."
	@pkill -f health_poller.py 2>/dev/null || true
	@pkill -f cleanup_daemon.sh 2>/dev/null || true
	@pkill -f api.py 2>/dev/null || true
	@for f in /opt/devops-sandbox/envs/*.json; do \
		[ -f "$$f" ] || continue; \
		ENV_ID=$$(jq -r '.id' "$$f"); \
		/opt/devops-sandbox/platform/destroy_env.sh "$$ENV_ID"; \
	done
	@echo "[✓] Platform stopped"

create:
	@read -p "Environment name: " NAME; \
	read -p "TTL in seconds (default 1800): " TTL; \
	TTL=$${TTL:-1800}; \
	/opt/devops-sandbox/platform/create_env.sh "$$NAME" "$$TTL"

destroy:
	@/opt/devops-sandbox/platform/destroy_env.sh $(ENV)

logs:
	@tail -f /opt/devops-sandbox/logs/$(ENV)/app.log

health:
	@echo "=== Environment Health Status ==="
	@for f in /opt/devops-sandbox/envs/*.json; do \
		[ -f "$$f" ] || continue; \
		ENV_ID=$$(jq -r '.id' "$$f"); \
		STATUS=$$(jq -r '.status' "$$f"); \
		NAME=$$(jq -r '.name' "$$f"); \
		echo "  $$ENV_ID ($$NAME): $$STATUS"; \
	done

simulate:
	@/opt/devops-sandbox/platform/simulate_outage.sh --env $(ENV) --mode $(MODE)

clean:
	@echo "[*] Cleaning all state..."
	@pkill -f health_poller.py 2>/dev/null || true
	@pkill -f cleanup_daemon.sh 2>/dev/null || true
	@pkill -f api.py 2>/dev/null || true
	@rm -rf /opt/devops-sandbox/envs/*.json
	@rm -rf /opt/devops-sandbox/logs/*
	@rm -rf /opt/devops-sandbox/nginx/conf.d/*.conf
	@docker kill -s HUP sandbox-nginx 2>/dev/null || true
	@echo "[✓] Clean complete"
