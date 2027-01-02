# Deploy FoodLens
Use a Linux VM with Python 3.12, a private persistent volume and HTTPS reverse proxy. Run as a dedicated unprivileged account. From server/ run:

    python3 -m venv .venv
    . .venv/bin/activate
    pip install -r requirements.txt
    pip install pytest
    python -m pytest -q

Set OPENAI_API_KEY and MODEL_API_KEY using your host's secret manager, plus FEEDBACK_DB pointing to an absolute SQLite path in the private volume. Restrict file access to the service user. Never use Flutter defines or client config for keys.

    umask 077
    uvicorn main:app --host 127.0.0.1 --port 8000 --workers 1 --no-access-log --proxy-headers --forwarded-allow-ips=127.0.0.1

Supervise this command with automatic restarts. Terminate TLS on the same machine. With nginx use the following inside the HTTPS server block:

    location / {
      client_max_body_size 4m;
      proxy_request_buffering off;
      proxy_http_version 1.1;
      proxy_set_header X-Forwarded-For $remote_addr;
      proxy_read_timeout 95s;
      proxy_pass http://127.0.0.1:8000;
      access_log off;
    }

Disable body logging, caching, tracing and disk buffering throughout the hosting stack. Disable swap or use encrypted swap. The application keeps a rolling per-IP limit (10 POSTs/minute) and four simultaneous requests in one process. Put a global spend cap and edge abuse protection in place before exposing these paid endpoints publicly. For replicas use shared rate limiting. No client secret is bundled.

Check GET /health for ready=true (presence only). Test POST /scan with Content-Type image/jpeg and a consenting meal image, then /report with the returned items as JSON. Nutrients are per 100 g. Use the verified HTTPS origin as API_URL. Validate provider data controls before publishing.

The 2.1 Android client sends flags directly to the category counter in both modes. The following applies only to older clients using the legacy /feedback route.

An authorized moderator should review flags daily in the private SQLite flags table, use references for deletion requests and track recurring issues. Never publish payloads. Rows expire after 29 days at startup and hourly while running. Exclude this volume from snapshots and enforce a 30-day cap even during downtime. Only deploy where the stated policy can be met.
