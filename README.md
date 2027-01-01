# Adey Infrastructure Hub (`adey-infra`)

Central orchestration, documentation, and activation checklist for the 12 self-hosted open-source services under `github.com/binyam-callcenter`.

> **Security Rule:** Never commit `.env` files, real secrets, certificates, or server IPs to any repository. All services bind to `127.0.0.1` and require a TLS-terminating reverse proxy.

---

## Activation Checklist

### 1. Server Prerequisites
- Ubuntu 22.04/24.04 (or equivalent Linux host) with root/sudo access
- **Docker Engine** and **Docker Compose v2** (`docker compose version`)
- **Git**, **OpenSSL** (`openssl rand -hex 32`), **curl**
- **Reverse Proxy**: Caddy (recommended for automatic Let's Encrypt TLS) or Nginx + Certbot
- **Firewall**: Allow inbound `22/tcp` (SSH), `80/tcp` (HTTP), and `443/tcp` (HTTPS) only; keep all service ports (`3000`–`9000`) closed to the public internet (bound to `127.0.0.1`).

### 2. Clone All 12 Service Repositories
Clone into `/opt/adey` (or set `ADEY_HOME=/your/path`):

```bash
export ADEY_HOME=/opt/adey
sudo mkdir -p "$ADEY_HOME" && sudo chown "$USER":"$USER" "$ADEY_HOME"
cd "$ADEY_HOME"

git clone https://github.com/binyam-callcenter/adey-infra.git
./adey-infra/deploy.sh --validate-only
```

`deploy.sh` clones/pulls all 12 repositories automatically:
- `adey-uptime-kuma` (`127.0.0.1:3001`)
- `adey-grafana-prometheus` (`127.0.0.1:3004`)
- `adey-meilisearch` (`127.0.0.1:7700`)
- `adey-chatwoot` (`127.0.0.1:3000`)
- `adey-cal-com` (`127.0.0.1:3002`)
- `adey-documenso` (`127.0.0.1:3003`)
- `adey-twenty-crm` (`127.0.0.1:3005`)
- `adey-listmonk` (`127.0.0.1:9000`)
- `adey-n8n` (`127.0.0.1:5678`)
- `adey-postiz` (`127.0.0.1:4007`)
- `adey-posthog` (`127.0.0.1:8000`)
- `adey-plausible` (`127.0.0.1:8001`)

### 3. Configure Secrets on Server Only
For each populated service directory:
```bash
cp .env.example .env
```
Edit `.env` and replace every placeholder (`CHANGE_ME*`, `REPLACE_WITH_*`, `replace_with_*`) with strong random values generated on the server (e.g. `openssl rand -hex 32` or `openssl rand -base64 32`).

Special per-service notes:
- **Documenso (`adey-documenso`)**: Generate `./certs/cert.p12` (or set `NEXT_PRIVATE_SIGNING_LOCAL_FILE_CONTENTS`) as documented in `adey-documenso/README.md`.
- **Chatwoot (`adey-chatwoot`)**: Ensure `REDIS_URL` password matches `REDIS_PASSWORD`, and verify `FRONTEND_URL` matches your chosen subdomain (`support.adeyapps.com.et` or `chat.adeyapps.com.et`).

### 4. DNS Configuration
Configure all `A` records pointing to `<SERVER_IP>` per [DNS.md](./DNS.md).

### 5. Reverse Proxy (Caddy / Nginx)
Configure one virtual host per subdomain forwarding to `127.0.0.1:<HOST_PORT>`.

Example Caddyfile block:
```caddy
status.adeyapps.com.et {
    reverse_proxy 127.0.0.1:3001
}
```

### 6. Start Order
Recommended startup order (handled automatically by `./deploy.sh`):
1. **Monitoring & Core Infra**: `adey-uptime-kuma`, `adey-grafana-prometheus`, `adey-meilisearch`
2. **Customer & Business Apps**: `adey-chatwoot`, `adey-cal-com`, `adey-documenso`, `adey-twenty-crm`, `adey-listmonk`, `adey-n8n`
3. **Marketing & Analytics**: `adey-postiz`, `adey-posthog`, `adey-plausible`

Validate before starting:
```bash
./adey-infra/deploy.sh --validate-only
./adey-infra/deploy.sh --dry-run
```

Start all ready services:
```bash
./adey-infra/deploy.sh
```

### 7. Health Checks
Verify container status and local loopback endpoints:
```bash
curl -fsS http://127.0.0.1:3001 >/dev/null && echo "uptime-kuma OK"
curl -fsS http://127.0.0.1:3004/api/health && echo "grafana OK"
curl -fsS http://127.0.0.1:7700/health && echo "meilisearch OK"
curl -fsS http://127.0.0.1:5678/healthz && echo "n8n OK"
curl -fsS http://127.0.0.1:9000/health && echo "listmonk OK"
curl -fsS http://127.0.0.1:3005/healthz && echo "twenty-crm OK"
```
Then verify public HTTPS endpoints (`https://<subdomain>`) and register them in Uptime Kuma.

### 8. Backups
- **PostgreSQL databases**: Schedule daily `pg_dump` jobs (or Supabase automated backups if using external Postgres) for Chatwoot, Cal.com, Documenso, Twenty CRM, Listmonk, and PostHog.
- **SQLite & file volumes**: Back up Docker volumes for `adey-n8n`, `adey-uptime-kuma`, `adey-meilisearch`, `adey-grafana-prometheus`, and `adey-documenso/certs`.
- **Secrets**: Store an encrypted offline backup of each service's `.env` file outside Git.
