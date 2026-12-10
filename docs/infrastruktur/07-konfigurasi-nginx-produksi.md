# 07 — Konfigurasi NGINX Produksi

**Status:** DRAF untuk ditinjau — **belum dipasang** · **Terkait:** 02 (jaringan), 04 (keamanan)
**Berkas target:** `infra/nginx/nginx.conf` (direproduksi dari dokumen ini setelah disetujui)

---

## 1. Cakupan

NGINX adalah **satu-satunya** layanan yang menerima lalu lintas publik (setelah Cloudflare). Tugasnya: HTTPS, reverse proxy, load balancing, health check pasif, rate limiting, header keamanan, batas ukuran, timeout, dan logging.

## 2. Berkas konfigurasi

```nginx
# /etc/nginx/nginx.conf — TIDORE HUB produksi (desain, menunggu persetujuan)
# Dibaca bersama dokumen 02-topologi-jaringan.md dan 04-arsitektur-keamanan.md

user www-data;
worker_processes auto;
pid /run/nginx.pid;
error_log /var/log/nginx/error.log warn;

events {
    worker_connections 2048;
    multi_accept on;
}

http {
    include       /etc/nginx/mime.types;
    default_type  application/octet-stream;

    # --- Logging terstruktur (dikirim ke Loki) ---------------------------
    log_format json_access escape=json
        '{"time":"$time_iso8601","remote_addr":"$remote_addr","host":"$host",'
        '"method":"$request_method","uri":"$uri","status":$status,'
        '"body_bytes_sent":$body_bytes_sent,"request_time":$request_time,'
        '"upstream_response_time":"$upstream_response_time",'
        '"http_user_agent":"$http_user_agent","request_id":"$request_id"}';
    access_log /var/log/nginx/access.log json_access;

    # --- Performa --------------------------------------------------------
    sendfile on;
    tcp_nopush on;
    keepalive_timeout 65;
    gzip on;
    gzip_types text/plain text/css application/json application/javascript image/svg+xml;
    server_tokens off;

    # --- Hanya IP Cloudflare yang boleh menyentuh origin ----------------
    set_real_ip_from 173.245.48.0/20;    # + feed IP Cloudflare lainnya (diperbarui otomatis)
    real_ip_header CF-Connecting-IP;

    # --- Batas & rate limiting ------------------------------------------
    limit_req_zone $binary_remote_addr zone=auth:10m rate=10r/m;
    limit_req_zone $binary_remote_addr zone=api:10m rate=60r/s;
    limit_conn_zone $binary_remote_addr zone=conn:10m;

    # --- Upstream aplikasi (port internal saja, TIDAK dipublikasikan) ----
    upstream api_backend {
        least_conn;
        server 127.0.0.1:5080 max_fails=3 fail_timeout=15s;
        server 127.0.0.1:5081 max_fails=3 fail_timeout=15s;   # tahap 2
        keepalive 32;
    }

    server {
        listen 80;
        listen [::]:80;
        server_name tidorehub.id api.tidorehub.id admin.tidorehub.id;
        return 308 https://$host$request_uri;
    }

    server {
        listen 443 ssl;
        listen [::]:443 ssl;
        http2 on;
        server_name tidorehub.id;

        # --- TLS (sertifikat origin Cloudflare / Let's Encrypt) -----------
        ssl_certificate     /etc/nginx/tls/fullchain.pem;
        ssl_certificate_key /etc/nginx/tls/privkey.pem;
        ssl_protocols       TLSv1.2 TLSv1.3;
        ssl_ciphers         ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384;
        ssl_prefer_server_ciphers off;
        ssl_session_cache   shared:SSL:10m;
        ssl_session_timeout 1d;
        ssl_stapling on;
        ssl_stapling_verify on;

        # --- Header keamanan --------------------------------------------
        add_header Strict-Transport-Security "max-age=63072000; includeSubDomains; preload" always;
        add_header X-Content-Type-Options "nosniff" always;
        add_header X-Frame-Options "DENY" always;
        add_header Referrer-Policy "strict-origin-when-cross-origin" always;
        add_header Permissions-Policy "geolocation=(self), microphone=(), camera=()" always;
        add_header Content-Security-Policy "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data: blob:; connect-src 'self' https://api.tidorehub.id; frame-ancestors 'none'; base-uri 'self'; form-action 'self'" always;
        add_header X-Request-Id $request_id always;

        # --- Batas permintaan --------------------------------------------
        client_max_body_size 30m;          # bukti maks 25 MB + overhead
        client_body_timeout 30s;
        client_header_timeout 15s;

        # --- Aset statis React ------------------------------------------
        location /assets/ {
            alias /var/www/tidorehub/assets/;
            expires 30d;
            add_header Cache-Control "public, immutable";
            access_log off;
        }

        location / {
            root /var/www/tidorehub;        # hasil build React (artefak statis)
            try_files $uri $uri/ /index.html;
        }

        # --- API: rate limit khusus untuk jalur masuk -------------------
        location /api/v1/auth/ {
            limit_req zone=auth burst=5 nodelay;
            limit_conn conn 20;
            proxy_pass http://api_backend;
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Request-Id $request_id;
            proxy_set_header Connection "";
            proxy_connect_timeout 5s;
            proxy_send_timeout 60s;
            proxy_read_timeout 60s;
        }

        # --- API umum ----------------------------------------------------
        location /api/ {
            limit_req zone=api burst=100 nodelay;
            limit_conn conn 50;
            proxy_pass http://api_backend;
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Request-Id $request_id;
            proxy_set_header Connection "";
            proxy_connect_timeout 5s;
            proxy_send_timeout 120s;        # unggah berkas
            proxy_read_timeout 120s;
            proxy_buffering on;
            proxy_request_buffering on;
        }

        # --- Endpoint kesehatan (untuk pemeriksaan luar) ------------------
        location = /healthz {
            access_log off;
            proxy_pass http://api_backend/api/v1/system/health;
        }

        # --- Larangan akses berkas sensitif ------------------------------
        location ~ /\. { deny all; }
    end
}
```

## 3. Pemetaan kebutuhan

| Kebutuhan | Bagian konfigurasi |
|---|---|
| HTTPS | `listen 443 ssl` + redirect 308 dari 80 + TLS 1.2/1.3 |
| Reverse proxy | `proxy_pass http://api_backend` |
| Upstream & load balancing | `upstream api_backend` (`least_conn`) |
| Health check | `location /healthz` + `max_fails/fail_timeout` (pasif; NGINX open source tidak punya health check aktif — pemantauan aktif dilakukan Prometheus blackbox) |
| Rate limiting | `limit_req_zone` (auth 10 r/menit, API 60 r/detik) + `limit_conn` |
| Header keamanan | HSTS, CSP, X-Frame-Options, nosniff, Referrer-Policy, Permissions-Policy |
| Batas ukuran | `client_max_body_size 30m` |
| Proxy timeout | `proxy_*_timeout` per lokasi |
| Access & error log | `log_format json_access` → Loki |
| Port internal tidak publik | Upstream hanya `127.0.0.1:508x` (tidak dibuka ke jaringan) |

## 4. Catatan & batasan

1. **Health check aktif** memerlukan NGINX Plus atau pengawas eksternal (Prometheus blackbox exporter) — dipilih: pengawas eksternal (biaya nol, terdokumentasi di dokumen 09).
2. Daftar IP Cloudflare diperbarui otomatis oleh skrip terjadwal; kegagalan pembaruan = alert.
3. CSP disesuaikan setelah aplikasi web final (hindari `unsafe-inline` bila memungkinkan — ditinjau ulang saat uji keamanan).
4. Sertifikat: origin certificate Cloudflare (jangka panjang) atau Let's Encrypt + auto-renew (uji sebelum produksi).
5. Konfigurasi divalidasi dengan `nginx -t` sebelum reload; reload tanpa downtime (`systemctl reload nginx`).

## 5. Pengujian konfigurasi (bukti)

| Uji | Cara | Lulus bila |
|---|---|---|
| Validasi sintaks | `nginx -t` | Sukses |
| Redirect HTTPS | `curl -I http://…` | 308 ke HTTPS |
| Header keamanan | `curl -sI https://…` | Semua header ada |
| HSTS | `curl -sI` | `Strict-Transport-Security` hadir |
| Rate limit masuk | `ab`/`wrk` ke `/api/v1/auth/masuk` | 429 setelah batas |
| Batas ukuran | Unggah 40 MB | 413 |
| Log JSON | Periksa berkas log | JSON valid, terkirim ke Loki |
| Tidak ada port terbuka lain | nmap dari luar | Hanya 443/80 |
| Upstream mati | Matikan API | 502 tercatat + alert Prometheus |

**Status:** menunggu tinjauan gerbang G-Infra-3.
