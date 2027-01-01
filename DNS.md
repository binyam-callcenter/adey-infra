# Adey Apps DNS Reference (`adeyapps.com.et`)

All services bind strictly to `127.0.0.1` on the host and are exposed externally via HTTPS reverse proxy (Caddy or Nginx) terminating TLS on ports `80`/`443`.

> **Note:** Replace `<SERVER_IP>` with your server's public IPv4 address when configuring DNS. Do not commit live DNS records or server IPs here.

| Subdomain | Type | Value | Proxied / Notes | Service | Host Port |
| --- | --- | --- | --- | --- | --- |
| `status.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (WebSockets enabled) | Uptime Kuma (`adey-uptime-kuma`) | `3001` |
| `grafana.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (TLS via proxy) | Grafana + Prometheus (`adey-grafana-prometheus`) | `3004` |
| `support.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (repo `.env.example` currently uses `chat.adeyapps.com.et`; align `FRONTEND_URL` before launch) | Chatwoot (`adey-chatwoot`) | `3000` |
| `book.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (TLS via proxy) | Cal.com (`adey-cal-com`) | `3002` |
| `sign.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (TLS via proxy) | Documenso (`adey-documenso`) | `3003` |
| `crm.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (WebSockets enabled) | Twenty CRM (`adey-twenty-crm`) | `3005` |
| `social.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (repo currently empty on GitHub) | Postiz (`adey-postiz`) | `4007` |
| `automation.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (WebSockets + OAuth webhooks) | n8n (`adey-n8n`) | `5678` |
| `search.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (TLS via proxy) | Meilisearch (`adey-meilisearch`) | `7700` |
| `analytics.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (repo currently empty on GitHub) | PostHog (`adey-posthog`) | `8000` |
| `stats.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (must use `8001` to avoid PostHog `8000` conflict; repo currently empty on GitHub) | Plausible (`adey-plausible`) | `8001` |
| `mail.adeyapps.com.et` | A | `<SERVER_IP>` | DNS-only or Proxied (TLS via proxy) | Listmonk (`adey-listmonk`) | `9000` |
